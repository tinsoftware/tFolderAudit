{ tFolderAudit – So sánh thư mục › "Xoá ở A các file đã có ở B" (PRO – pfCmpDelete).
  Dùng khi đã lưu / chép A sang B và muốn giải phóng A: chỉ xử lý file A đã XÁC MINH có bản trùng từng byte ở B
  (TCmpResult.Verified – cùng đường dẫn hoặc ở chỗ khác trong B). An toàn:
  - ngay trước khi xử lý đọc lại cả hai bên (cùng dung lượng + so từng byte) – file vừa sửa / đang khoá / bản ở B đã mất → bỏ qua
  - không đụng thư mục hệ thống (DupProtectedPath); từ chối khi A và B lồng nhau
  - 3 cách: Cách ly (hoàn tác được – cùng nhật ký với Tìm trùng) · Thùng rác (chỉ ổ trên máy) · Xoá vĩnh viễn
  - nhật ký <cấu hình>\cmp-log\*.csv; xoá xong dọn thư mục rỗng chỉ trên đường dẫn của file đã xử lý (không theo liên kết)
  Không phụ thuộc LCL (giao diện, dòng lệnh, bản máy chủ dùng chung). }
unit tfa_cmpdel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_cmpdir, tfa_dupact;

type
  TCmpDelStats = record
    Done, Skipped, Dirs: Integer;
    Freed: Int64;
    LogFile: string;
    QuarDir: string;      // thư mục cách ly của lần này (DA_QUAR)
    Error: string;        // lỗi chặn cả lần chạy (A, B lồng nhau…)
  end;

{ lý do không cho xoá ('' = được): kết quả so với danh mục, chưa so nội dung, A/B lồng nhau, Thùng rác trên ổ mạng }
function CmpDeleteProblem(R: TCmpResult; Action: Integer): string;
{ Action: DA_QUAR / DA_RECYCLE / DA_DELETE. DryRun: chỉ kiểm tra còn trên đĩa + dung lượng, không thay đổi gì.
  Skips (có thể nil): mỗi file bỏ qua một dòng "đường dẫn – lý do". }
function CmpDeleteVerified(R: TCmpResult; Action: Integer; const QuarBase: string; OwnerWnd: THandle; DryRun: Boolean;
  Progress: TDupActProgress; Cancel: PBoolean; Skips: TStrings): TCmpDelStats;
function CmpLogDir: string;

implementation

uses
  StrUtils, tfa_fmt, tfa_i18n, tfa_sys, tfa_profiles, tfa_copy;

function CmpLogDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'cmp-log' + PathDelim;
end;

function SameP(const A, B: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := SameText(A, B);
  {$ELSE}
  Result := A = B;
  {$ENDIF}
end;

{ Child nằm trong (hoặc là) Parent }
function Under(const Child, Parent: string): Boolean;
var
  c, p: string;
begin
  c := IncludeTrailingPathDelimiter(ExpandFileName(Child));
  p := IncludeTrailingPathDelimiter(ExpandFileName(Parent));
  Result := SameP(Copy(c, 1, Length(p)), p);
end;

function CmpDeleteProblem(R: TCmpResult; Action: Integer): string;
begin
  Result := '';
  if R = nil then
    Exit(_('Chưa có kết quả so sánh.'));
  if R.ManifestMode then
    Exit(_('Chỉ xoá được khi so hai thư mục (không áp cho kiểm tra theo danh mục).'));
  if R.Cancelled then
    Exit(_('Lần so sánh đã dừng giữa chừng – so lại cho đủ rồi mới xoá.'));
  if not (R.Opt.Content or R.Opt.Anywhere) then
    Exit(_('Cần so theo nội dung ("So nội dung" hoặc "Tìm ở bất kỳ đâu trong B") để xác minh từng file trước khi xoá.'));
  if Under(R.RootA, R.RootB) or Under(R.RootB, R.RootA) then
    Exit(_('A và B lồng nhau (thư mục này nằm trong thư mục kia) – không xoá để tránh mất bản lưu.'));
  if R.VerCount = 0 then
    Exit(_('Không có file nào của A đã xác minh có ở B.'));
  if (Action = DA_RECYCLE) and IsNetworkPath(R.RootA) then
    Exit(_('A là ổ mạng – không có Thùng rác. Chọn Cách ly hoặc Xoá vĩnh viễn.'));
end;

function CmpDeleteVerified(R: TCmpResult; Action: Integer; const QuarBase: string; OwnerWnd: THandle; DryRun: Boolean;
  Progress: TDupActProgress; Cancel: PBoolean; Skips: TStrings): TCmpDelStats;
var
  i, k: Integer;
  lg, parents: TStringList;
  stamp, actKey, pa, pb, dst, err, d, rootA: string;
  same, rerr: Boolean;

  procedure AddLog(const Path: string; Size: Int64; const Keep, Dest, Res: string);
  begin
    lg.Add(CsvField(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now), ';') + ';' + actKey + ';' + CsvField(Path, ';') + ';' +
      IntToStr(Size) + ';;' + CsvField(Keep, ';') + ';' + CsvField(Dest, ';') + ';' + CsvField(Res, ';'));
  end;

  procedure Skip(const Path, Keep: string; Size: Int64; const Why: string);
  begin
    Inc(Result.Skipped);
    if Skips <> nil then
      Skips.Add(Path + ' – ' + Why);
    if not DryRun then
      AddLog(Path, Size, Keep, '', _('BỎ QUA: ') + Why);
  end;

  procedure SaveQuarLog;
  begin
    if (Action = DA_QUAR) and not DryRun and (Result.Done > 0) then
      try
        lg.SaveToFile(Result.QuarDir + QUAR_LOG);
      except
      end;
  end;

begin
  Result := Default(TCmpDelStats);
  Result.Error := CmpDeleteProblem(R, Action);
  if Result.Error <> '' then
    Exit;
  case Action of
    DA_QUAR: actKey := 'quarantine';
    DA_RECYCLE: actKey := 'recycle';
    DA_DELETE: actKey := 'delete';
  else
    Result.Error := 'action';
    Exit;
  end;
  stamp := FormatDateTime('yyyymmdd-hhnnss', Now);
  rootA := IncludeTrailingPathDelimiter(R.RootA);
  if Action = DA_QUAR then
  begin
    if QuarBase <> '' then
      Result.QuarDir := IncludeTrailingPathDelimiter(QuarBase) + stamp + PathDelim
    else
      Result.QuarDir := IncludeTrailingPathDelimiter(DupDefaultQuarDir(R.RootA)) + stamp + PathDelim;
    // thư mục cách ly không được nằm trong B (B là bản lưu – không trộn file vào)
    if Under(Result.QuarDir, R.RootB) then
    begin
      Result.Error := _('Thư mục cách ly nằm trong B – chọn chỗ khác.');
      Exit;
    end;
  end;
  lg := TStringList.Create;
  parents := TStringList.Create;
  try
  try
    parents.Sorted := True;
    parents.Duplicates := dupIgnore;
    lg.Add(#$EF#$BB#$BF + 'time;action;path;size;xxh64;keep;dest;result');
    for i := 0 to R.VerCount - 1 do
    begin
      if (Cancel <> nil) and Cancel^ then
        Break;
      pa := rootA + R.Verified[i].RelA;
      pb := IncludeTrailingPathDelimiter(R.RootB) + R.Verified[i].RelB;
      if Assigned(Progress) then
        Progress(i, R.VerCount, pa);
      if DupProtectedPath(pa) then
      begin
        Skip(pa, pb, R.Verified[i].Size, _('thư mục / file hệ thống'));
        Continue;
      end;
      if not FileExists(pa) then
      begin
        Skip(pa, pb, R.Verified[i].Size, _('không còn ở A'));
        Continue;
      end;
      if not FileExists(pb) then
      begin
        Skip(pa, pb, R.Verified[i].Size, _('bản ở B không còn – không xoá'));
        Continue;
      end;
      if (FileSizeOf(pa) <> R.Verified[i].Size) or (FileSizeOf(pb) <> R.Verified[i].Size) then
      begin
        Skip(pa, pb, R.Verified[i].Size, _('dung lượng đã đổi từ lúc so – không xoá'));
        Continue;
      end;
      if DryRun then
      begin
        Inc(Result.Done);
        Inc(Result.Freed, R.Verified[i].Size);
        Continue;
      end;
      // đọc lại cả hai bên ngay trước khi xoá
      same := SameContent(pa, pb, rerr, Cancel);
      if (Cancel <> nil) and Cancel^ then
        Break;
      if rerr then
      begin
        Skip(pa, pb, R.Verified[i].Size, _('không đọc lại được (đang mở / khoá?)'));
        Continue;
      end;
      if not same then
      begin
        Skip(pa, pb, R.Verified[i].Size, _('nội dung đã khác từ lúc so – không xoá'));
        Continue;
      end;
      dst := '';
      case Action of
        DA_QUAR:
          begin
            dst := Result.QuarDir + R.Verified[i].RelA;
            same := MoveOne(pa, dst, err);
          end;
        DA_RECYCLE: same := RecycleOne(pa, OwnerWnd, err);
        DA_DELETE: same := DeleteOne(pa, err);
      end;
      if not same then
      begin
        Skip(pa, pb, R.Verified[i].Size, err);
        Continue;
      end;
      Inc(Result.Done);
      Inc(Result.Freed, R.Verified[i].Size);
      AddLog(pa, R.Verified[i].Size, pb, dst, 'OK');
      parents.Add(ExtractFileDir(pa));
      // nhật ký cách ly ghi định kỳ – dừng giữa chừng vẫn hoàn tác được
      if Result.Done mod 100 = 0 then
        SaveQuarLog;
    end;
    if not DryRun then
    begin
      // dọn thư mục rỗng chỉ trên đường dẫn của file đã xử lý, từ sâu lên, không xoá gốc A, không theo liên kết
      for k := parents.Count - 1 downto 0 do
      begin
        d := parents[k];
        while (Length(IncludeTrailingPathDelimiter(d)) > Length(rootA)) and Under(d, R.RootA) do
        begin
          if (FileGetAttr(d) <> -1) and ((FileGetAttr(d) and faSymLink) <> 0) then
            Break;
          if not RemoveDir(d) then
            Break;
          Inc(Result.Dirs);
          d := ExtractFileDir(ExcludeTrailingPathDelimiter(d));
        end;
      end;
      try
        ForceDirectories(CmpLogDir);
        Result.LogFile := CmpLogDir + stamp + '_' + actKey + '.csv';
        lg.SaveToFile(Result.LogFile);
      except
        Result.LogFile := '';
      end;
      SaveQuarLog;
    end;
  except
    SaveQuarLog;
    raise;
  end;
  finally
    parents.Free;
    lg.Free;
  end;
end;

end.
