{ tFolderAudit – xuất báo cáo tách theo nhóm dữ liệu / khối.
  Một lần quét → báo cáo tổng hợp (tuỳ chọn) + mỗi nhóm dữ liệu (hoặc mỗi nhóm) một báo cáo riêng: phạm vi = chỉ thư mục
  của nhóm dữ liệu đó (gồm cả nhóm con nằm trong nó), dung lượng & phân quyền chỉ của nhóm dữ liệu đó – gửi riêng từng phòng ban.
  Quyền chỉ đọc một lần (bộ nhớ đệm trong tfa_report) rồi lọc cho từng báo cáo. }
unit tfa_split;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model, tfa_report, tfa_profiles, tfa_manifest;

const
  SPLIT_NONE = 0;
  SPLIT_UNIT = 1;
  SPLIT_GROUP = 2;

type
  TSplitPart = record
    Title: string;      // tên nhóm dữ liệu / nhóm – ghi vào tiêu đề & tên file
    Spec: string;       // bảng ánh xạ chỉ gồm các nhóm dữ liệu của phần này
    Count: Integer;     // số nhóm dữ liệu
  end;
  TSplitParts = array of TSplitPart;

  TSplitSay = procedure(const S: string) of object;

  TExportJob = record
    HtmlFile, PdfFile, CsvFile: string;   // file báo cáo ('' = không xuất) – đã thay {name} {date}…;
                                          // {unit} thay theo từng phần, không có thì thêm _<tên nhóm dữ liệu>
    Split: Integer;          // SPLIT_*
    Summary: Boolean;        // khi tách: kèm báo cáo tổng hợp
    OneFile: Boolean;        // khi tách: một file – tổng quan trước, chi tiết từng phần ở các trang sau
    CmpFile: string;         // ảnh chụp lần quét trước để so sánh ('' = không)
  end;

{ các phần khi tách (đọc từ bảng nhóm dữ liệu của báo cáo đầy đủ) }
function SplitParts(R: TReport; Mode: Integer): TSplitParts;
{ tên file của một phần: thay {unit}, không có thì thêm _<tên> vào cuối }
function SplitOutName(const Base, Title: string): string;
{ xuất theo Job; Done nhận danh sách file đã ghi; Units = bảng nhóm dữ liệu của báo cáo đầy đủ (để lưu lịch sử).
  Lỗi ghi file → ngoại lệ (đã ghi được gì vẫn có trong Done). }
procedure RunExport(Root: TDirNode; Prof: TReportProfile; const Info: TScanInfo; const Job: TExportJob;
  Done: TStrings; out Units: TUnitRowArray; Say: TSplitSay = nil);
{ tiến độ đọc nội dung file khi xuất kèm danh mục SHA-256 (giao diện gán để hiện tiến độ / cho dừng) }
var
  ExportManifestProgress: TManifestProgress = nil;

function SplitModeName(Mode: Integer): string;
{ danh sách lựa chọn cho hộp thoại (theo thứ tự SPLIT_* / cách xuất: 0 nhiều file · 1 một file) }
procedure SplitModeItems(L: TStrings);
procedure SplitOutItems(L: TStrings);
{ các phần tính nhanh từ cây (không dựng báo cáo) – cho hộp thoại xuất }
function SplitPartsFor(Root: TDirNode; Prof: TReportProfile; Mode: Integer): TSplitParts;
{ hồ sơ của một phần (người gọi giải phóng) }
function PartProfile(Prof: TReportProfile; const Part: TSplitPart): TReportProfile;
{ xem trước một file (tổng quan + chi tiết từng phần) – không đọc quyền; trả về TPdfPreview }
function MakeBookPreview(Prof: TReportProfile; Root: TDirNode; const Info: TScanInfo; Mode: Integer;
  out Err: string): TObject;

implementation

uses
  StrUtils, tfa_combo, tfa_html, tfa_pdf, tfa_snapshot, tfa_fmt, tfa_i18n, tfa_pro;

function SplitModeName(Mode: Integer): string;
begin
  case Mode of
    SPLIT_UNIT: Result := _('mỗi nhóm dữ liệu một file');
    SPLIT_GROUP: Result := _('mỗi khối một file');
  else
    Result := _('không tách');
  end;
end;

procedure SplitModeItems(L: TStrings);
begin
  L.Clear;
  L.Add(_('Không tách – một báo cáo'));
  L.Add(_('Theo từng nhóm dữ liệu'));
  L.Add(_('Theo khối'));
end;

procedure SplitOutItems(L: TStrings);
begin
  L.Clear;
  L.Add(_('Mỗi nhóm dữ liệu một file riêng'));
  L.Add(_('Một file: tổng quan trước, chi tiết từng nhóm dữ liệu ở các trang sau'));
end;

function UnderDir(const Path, Dir: string): Boolean;
var
  d: string;
begin
  d := IncludeTrailingPathDelimiter(Dir);
  Result := SameText(Copy(IncludeTrailingPathDelimiter(Path), 1, Length(d)), d);
end;

function SpecEntry(const U: TUnitRow): string;
begin
  // tên thư mục có ; = | (hiếm) thì không ghi được vào bảng ánh xạ – bỏ ký tự đó, khớp bằng ?
  Result := StringReplace(StringReplace(StringReplace(U.Name, ';', '?', [rfReplaceAll]), '=', '?', [rfReplaceAll]),
    '|', '?', [rfReplaceAll]);
  if U.Title <> '' then
    Result := Result + ' = ' + U.Title
  else if Result <> U.Name then
    Result := Result + ' = ' + StringReplace(StringReplace(UnitLabel(U), ';', ',', [rfReplaceAll]), '|', '/', [rfReplaceAll]);
  if U.Group <> '' then
    Result := Result + ' | ' + U.Group;
end;

function Usable(const U: TUnitRow): Boolean;
begin
  Result := (not U.IsRest) and (not U.Missing) and (U.Dir <> nil);
end;

function SplitParts(R: TReport; Mode: Integer): TSplitParts;
var
  i, j, n: Integer;
  key: string;
  keys: TStringList;
begin
  Result := nil;
  if Mode = SPLIT_UNIT then
  begin
    for i := 0 to High(R.Units) do
      if Usable(R.Units[i]) then
      begin
        n := Length(Result);
        SetLength(Result, n + 1);
        Result[n].Title := UnitLabel(R.Units[i]);
        Result[n].Spec := SpecEntry(R.Units[i]);
        Result[n].Count := 1;
        // nhóm con nằm trong nhóm dữ liệu này: đi kèm (báo cáo phòng gồm cả các bộ phận bên trong)
        for j := 0 to High(R.Units) do
          if (j <> i) and Usable(R.Units[j]) and UnderDir(R.Units[j].Path, R.Units[i].Path) and
            not SameText(IncludeTrailingPathDelimiter(R.Units[j].Path), IncludeTrailingPathDelimiter(R.Units[i].Path)) then
          begin
            Result[n].Spec := Result[n].Spec + ';' + SpecEntry(R.Units[j]);
            Inc(Result[n].Count);
          end;
      end;
  end
  else if Mode = SPLIT_GROUP then
  begin
    keys := TStringList.Create;
    try
      keys.CaseSensitive := False;
      for i := 0 to High(R.Units) do
        if Usable(R.Units[i]) then
        begin
          key := R.Units[i].Group;
          if key = '' then
            key := UnitLabel(R.Units[i]);   // chưa gán nhóm: đứng riêng
          j := keys.IndexOf(key);
          if j < 0 then
          begin
            j := keys.Add(key);
            SetLength(Result, j + 1);
            Result[j].Title := key;
            Result[j].Spec := '';
            Result[j].Count := 0;
          end;
          if Result[j].Spec <> '' then
            Result[j].Spec := Result[j].Spec + ';';
          Result[j].Spec := Result[j].Spec + SpecEntry(R.Units[i]);
          Inc(Result[j].Count);
        end;
    finally
      keys.Free;
    end;
  end;
end;

function SplitPartsFor(Root: TDirNode; Prof: TReportProfile; Mode: Integer): TSplitParts;
var
  r: TReport;
begin
  Result := nil;
  if (Mode = SPLIT_NONE) or (Trim(Prof.Units) = '') then
    Exit;
  r := TReport.Create;
  try
    r.Units := ComputeUnits(Root, Prof.Units, False, Now - 3650, Prof.UnitsNet);
    Result := SplitParts(r, Mode);
  finally
    r.Free;
  end;
end;

function PartProfile(Prof: TReportProfile; const Part: TSplitPart): TReportProfile;
begin
  Result := TReportProfile.Create;
  Result.Assign(Prof);
  Result.Units := Part.Spec;
  Result.SecUnits := True;
  Result.UnitScope := True;
  Result.UnitsRest := False;
  Result.SplitBy := SPLIT_NONE;
  if Trim(Prof.Title) <> '' then
    Result.Title := Prof.Title + ' – ' + Part.Title
  else
    Result.Title := Part.Title;
end;

{ báo cáo cho xem trước: bỏ phần đọc quyền / so sánh (chậm), giữ chỗ ghi chú "lập khi xuất" }
function PreviewReport(Prof: TReportProfile; Root: TDirNode; const Info: TScanInfo): TReport;
var
  p: TReportProfile;
begin
  p := TReportProfile.Create;
  try
    p.Assign(Prof);
    p.SecPerm := False;
    p.SecCompare := False;
    Result := BuildReport(Root, p, Info);
    if Prof.SecPerm then
    begin
      Result.P.SecPerm := True;
      Result.Combo := Default(TComboData);
      Result.Combo.Skipped := True;
    end;
  finally
    p.Free;
  end;
end;

function MakeBookPreview(Prof: TReportProfile; Root: TDirNode; const Info: TScanInfo; Mode: Integer;
  out Err: string): TObject;
var
  full: TReport;
  reps: array of TReport;
  parts: TSplitParts;
  pp: TReportProfile;
  i: Integer;
begin
  Result := nil;
  Err := '';
  full := nil;
  reps := nil;
  try
    try
      full := PreviewReport(Prof, Root, Info);
      parts := SplitParts(full, Mode);
      for i := 0 to High(parts) do
      begin
        pp := PartProfile(Prof, parts[i]);
        try
          SetLength(reps, i + 1);
          reps[i] := PreviewReport(pp, Root, Info);
          reps[i].PartTitle := parts[i].Title;
        finally
          pp.Free;
        end;
      end;
      Result := BuildPdfPreviewBook(full, reps);
    except
      on E: Exception do
        Err := E.Message;
    end;
  finally
    for i := 0 to High(reps) do
      reps[i].Free;
    full.Free;
  end;
end;

function SplitOutName(const Base, Title: string): string;
var
  t, ext: string;
begin
  ext := ExtractFileExt(Base);
  if ext <> '' then
    Exit(SplitOutName(ChangeFileExt(Base, ''), Title) + ext);
  t := SafeFileName(Title);
  if t = '' then
    t := 'don_vi';
  if Pos('{unit}', LowerCase(Base)) > 0 then
    Result := StringReplace(Base, '{unit}', t, [rfReplaceAll, rfIgnoreCase])
  else
    Result := Base + '_' + t;
end;

procedure RunExport(Root: TDirNode; Prof: TReportProfile; const Info: TScanInfo; const Job: TExportJob;
  Done: TStrings; out Units: TUnitRowArray; Say: TSplitSay);
var
  full, rep: TReport;
  parts: TSplitParts;
  pp: TReportProfile;
  i: Integer;
  fn: string;

  procedure Note(const S: string);
  begin
    if Assigned(Say) then
      Say(S);
  end;

  function Summ(const F: string): string;
  begin
    Result := F;
    if Pos('{unit}', LowerCase(F)) > 0 then
      Result := StringReplace(F, '{unit}', SafeFileName(_('Tổng hợp')), [rfReplaceAll, rfIgnoreCase]);
  end;

  procedure Put(const F: string);
  begin
    ForceDirectories(ExtractFileDir(ExpandFileName(F)));
  end;

  { Part = '' → báo cáo tổng hợp }
  procedure WriteOne(R: TReport; const Part: string; TreeCsv: Boolean);
  begin
    if Job.HtmlFile <> '' then
    begin
      fn := IfThen(Part = '', Summ(Job.HtmlFile), SplitOutName(Job.HtmlFile, Part));
      Put(fn);
      WriteHtmlReport(R, fn);
      Done.Add(fn);
      Note('HTML: ' + fn);
    end;
    if Job.PdfFile <> '' then
    begin
      fn := IfThen(Part = '', Summ(Job.PdfFile), SplitOutName(Job.PdfFile, Part));
      Put(fn);
      WritePdfReport(R, fn);
      Done.Add(fn);
      Note('PDF:  ' + fn);
    end;
    if Job.CsvFile <> '' then
    begin
      fn := IfThen(Part = '', Summ(Job.CsvFile), SplitOutName(Job.CsvFile, Part));
      Put(fn);
      if TreeCsv then
      begin
        WriteCsv(Root, fn, Prof.CsvSep);
        Done.Add(fn);
        Note('CSV:  ' + fn);
      end;
      if Length(R.Units) > 0 then
      begin
        fn := ChangeFileExt(fn, '') + '_units.csv';
        WriteUnitsCsv(R.Units, fn, Prof.CsvSep);
        Done.Add(fn);
        Note('CSV:  ' + fn);
      end;
    end;
  end;

  procedure Cmp(R: TReport; Tell: Boolean);
  begin
    if Prof.SecCompare and (Job.CmpFile <> '') and AttachCompare(R, Root, Job.CmpFile) and Tell then
      Note(_('So với ') + FmtDate(R.CmpTime) + ': ' + FmtSizeDelta(R.TotalSize - R.CmpSize));
  end;

  { báo cáo một phần (nhóm dữ liệu / nhóm) }
  function PartReport(const Part: TSplitPart): TReport;
  begin
    pp := PartProfile(Prof, Part);
    try
      Note(Format(_('Báo cáo riêng: %s (%d nhóm dữ liệu)'), [Part.Title, Part.Count]));
      Result := BuildReport(Root, pp, Info);
      Result.PartTitle := Part.Title;
      Result.Trend.Has := False;   // xu hướng & chủ sở hữu chỉ có ở báo cáo tổng
      Result.Owners.Has := False;
      Result.OwnersPending := False;
      Cmp(Result, False);
    finally
      pp.Free;
    end;
  end;

  procedure WriteBook(Main: TReport; const Reps: array of TReport);
  begin
    if Job.HtmlFile <> '' then
    begin
      fn := Summ(Job.HtmlFile);
      Put(fn);
      WriteHtmlReportBook(Main, Reps, fn);
      Done.Add(fn);
      Note('HTML: ' + fn);
    end;
    if Job.PdfFile <> '' then
    begin
      fn := Summ(Job.PdfFile);
      Put(fn);
      WritePdfReportBook(Main, Reps, fn);
      Done.Add(fn);
      Note('PDF:  ' + fn);
    end;
    if Job.CsvFile <> '' then
    begin
      fn := Summ(Job.CsvFile);
      Put(fn);
      WriteCsv(Root, fn, Prof.CsvSep);
      Done.Add(fn);
      Note('CSV:  ' + fn);
      if Length(Main.Units) > 0 then
      begin
        fn := ChangeFileExt(fn, '') + '_units.csv';
        WriteUnitsCsv(Main.Units, fn, Prof.CsvSep);
        Done.Add(fn);
        Note('CSV:  ' + fn);
      end;
    end;
  end;

var
  reps: array of TReport;
  k: Integer;
begin
  Units := nil;
  parts := nil;
  ComboCacheBegin;
  try
    full := BuildReport(Root, Prof, Info);
    try
      Cmp(full, True);
      // danh mục SHA-256 (PRO · thử nghiệm) – ghi cạnh báo cáo, tóm tắt vào báo cáo tổng
      if Prof.SecManifest and ProAllowed(pfManifest) and not Info.Partial then
      begin
        fn := '';
        if Job.HtmlFile <> '' then fn := Summ(Job.HtmlFile)
        else if Job.PdfFile <> '' then fn := Summ(Job.PdfFile)
        else if Job.CsvFile <> '' then fn := Summ(Job.CsvFile);
        if fn <> '' then
        begin
          Put(fn);
          Note(Format(_('Danh mục SHA-256: đọc nội dung %s file (%s)…'), [FmtInt(Root.TotalFiles), FmtSize(Root.TotalSize)]));
          full.Manifest := ExportManifest(Root, ChangeFileExt(fn, ''), Prof.CsvSep, ExportManifestProgress);
          Done.Add(full.Manifest.CsvFile);
          Done.Add(full.Manifest.SumFile);
          Note('SHA-256: ' + full.Manifest.SumFile + IfThen(full.Manifest.Partial, _(' (đã dừng – chưa đủ)'), ''));
        end;
      end;
      Units := Copy(full.Units, 0, Length(full.Units));
      if Job.Split <> SPLIT_NONE then
        parts := SplitParts(full, Job.Split);
      if Job.OneFile and (Length(parts) > 0) then
      begin
        // một file: tổng quan + chi tiết từng phần
        reps := nil;
        try
          for i := 0 to High(parts) do
          begin
            SetLength(reps, i + 1);
            reps[i] := PartReport(parts[i]);
          end;
          WriteBook(full, reps);
        finally
          for k := 0 to High(reps) do
            reps[k].Free;
        end;
        Exit;
      end;
      // tổng hợp: khi không tách, khi chọn kèm, hoặc khi không có nhóm dữ liệu nào để tách
      if (Job.Split = SPLIT_NONE) or Job.Summary or (Length(parts) = 0) then
        WriteOne(full, '', True)
      else if Job.CsvFile <> '' then
      begin
        fn := Summ(Job.CsvFile);   // cây đầy đủ ghi một lần
        Put(fn);
        WriteCsv(Root, fn, Prof.CsvSep);
        Done.Add(fn);
        Note('CSV:  ' + fn);
      end;
    finally
      full.Free;
    end;
    for i := 0 to High(parts) do
    begin
      rep := PartReport(parts[i]);
      try
        WriteOne(rep, parts[i].Title, False);
      finally
        rep.Free;
      end;
    end;
  finally
    ComboCacheEnd;
  end;
end;

end.
