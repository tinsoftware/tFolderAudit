{ tFolderAudit – dung lượng theo chủ sở hữu (Owner) của file: phần chọn thêm khi xuất báo cáo dung lượng.
  Đọc chủ sở hữu TỪNG FILE (mỗi file một lần gọi API) nên chậm với thư mục lớn / ổ mạng – mặc định tắt.
  Windows: SID chủ sở hữu → tên tài khoản (AD / cục bộ); Linux / NAS: uid → tên trong /etc/passwd.
  Kết quả lưu tạm theo lần quét để xem trước / xuất nhiều định dạng không phải đọc lại. }
unit tfa_owners;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model;

const
  OWNERS_TOP = 30;   // số chủ sở hữu liệt kê; còn lại gộp "Khác"

type
  TOwnerRow = record
    Sid, Account: string;
    Files, Size: Int64;
    Orphan: Boolean;     // SID không còn tài khoản (đã xoá)
    Other: Boolean;      // dòng gộp "Khác"
  end;
  TOwnerRowArray = array of TOwnerRow;

  TOwnerStats = record
    Has: Boolean;
    Rows: TOwnerRowArray;
    Checked, Failed: Int64;   // số file đọc được / không đọc được chủ sở hữu
    TotalSize: Int64;
    ElapsedMs: Int64;
  end;

{ đọc chủ sở hữu mọi file dưới Root (dùng lại kết quả nếu cùng lần quét);
  Cancel <> nil và Cancel^ = True → dừng (xét mỗi thư mục), trả kết quả rỗng }
function ComputeOwners(Root: TDirNode; MaxRows: Integer = OWNERS_TOP; Cancel: PBoolean = nil): TOwnerStats;
procedure ClearOwnersCache;
procedure WriteOwnersCsv(const O: TOwnerStats; const FileName: string; Sep: Char);

implementation

uses
  Math, StrUtils, tfa_acl, tfa_fmt, tfa_i18n;

var
  CacheRoot: TDirNode = nil;
  CacheFiles: Int64 = -1;
  CacheSize: Int64 = -1;
  CacheMax: Integer = 0;
  Cache: TOwnerStats;

procedure ClearOwnersCache;
begin
  CacheRoot := nil;
  CacheFiles := -1;
  Cache := Default(TOwnerStats);
end;

function ComputeOwners(Root: TDirNode; MaxRows: Integer; Cancel: PBoolean): TOwnerStats;
var
  own: TStringList;
  rows: TOwnerRowArray;
  server: string;
  t0: QWord;
  i, k: Integer;
  info: TPrincipalInfo;
  tmp: TOwnerRow;
  other: TOwnerRow;

  procedure Add(const Sid: string; Size: Int64);
  var
    j: Integer;
  begin
    j := own.IndexOf(Sid);
    if j < 0 then
    begin
      SetLength(rows, Length(rows) + 1);
      rows[High(rows)] := Default(TOwnerRow);
      rows[High(rows)].Sid := Sid;
      own.AddObject(Sid, TObject(PtrInt(High(rows))));
      j := High(rows);
    end
    else
      j := PtrInt(own.Objects[j]);
    Inc(rows[j].Files);
    Inc(rows[j].Size, Size);
  end;

  procedure Walk(D: TDirNode);
  var
    j: Integer;
    base, sid: string;
  begin
    if (Cancel <> nil) and Cancel^ then
      Exit;
    base := IncludeTrailingPathDelimiter(D.FullPath);
    for j := 0 to D.FileCount - 1 do
    begin
      if D.Files[j].Deleted then
        Continue;
      if ReadOwner(base + D.Files[j].Name, sid) and (sid <> '') then
      begin
        Inc(Result.Checked);
        Add(sid, D.Files[j].Size);
      end
      else
        Inc(Result.Failed);
    end;
    for j := 0 to D.DirCount - 1 do
      Walk(D.Dirs[j]);
  end;

begin
  if (Root <> nil) and (Root = CacheRoot) and (Root.TotalFiles = CacheFiles) and (Root.TotalSize = CacheSize) and
    (MaxRows = CacheMax) then
    Exit(Cache);
  Result := Default(TOwnerStats);
  if Root = nil then
    Exit;
  t0 := GetTickCount64;
  rows := nil;
  own := TStringList.Create;
  own.Sorted := True;
  try
    Walk(Root);
  finally
    own.Free;
  end;
  if (Cancel <> nil) and Cancel^ then
    Exit(Default(TOwnerStats));   // đã huỷ → không lưu đệm kết quả dở
  server := ServerOfPath(Root.FullPath);
  for i := 0 to High(rows) do
  begin
    info := ResolveSid(rows[i].Sid, server);
    rows[i].Orphan := not info.Resolved and (Copy(rows[i].Sid, 1, 4) = 'S-1-');
    if info.Resolved then
      rows[i].Account := IfThen(info.Account <> '', info.Account, info.Name)
    else
      rows[i].Account := rows[i].Sid;
    if (info.Display <> '') and (info.Display <> info.Name) then
      rows[i].Account := rows[i].Account + ' (' + info.Display + ')';
    Inc(Result.TotalSize, rows[i].Size);
  end;
  // nhiều dung lượng trước
  for i := 1 to High(rows) do
  begin
    tmp := rows[i];
    k := i - 1;
    while (k >= 0) and (rows[k].Size < tmp.Size) do
    begin
      rows[k + 1] := rows[k];
      Dec(k);
    end;
    rows[k + 1] := tmp;
  end;
  if Length(rows) > MaxRows then
  begin
    other := Default(TOwnerRow);
    other.Other := True;
    for i := MaxRows to High(rows) do
    begin
      Inc(other.Files, rows[i].Files);
      Inc(other.Size, rows[i].Size);
    end;
    other.Account := Format(_('Khác (%d chủ sở hữu)'), [Length(rows) - MaxRows]);
    SetLength(rows, MaxRows + 1);
    rows[MaxRows] := other;
  end;
  Result.Rows := rows;
  Result.Has := True;
  Result.ElapsedMs := GetTickCount64 - t0;
  CacheRoot := Root;
  CacheFiles := Root.TotalFiles;
  CacheSize := Root.TotalSize;
  CacheMax := MaxRows;
  Cache := Result;
end;

procedure WriteOwnersCsv(const O: TOwnerStats; const FileName: string; Sep: Char);
var
  L: TStringList;
  i: Integer;
begin
  L := TStringList.Create;
  try
    L.Add(_('Chủ sở hữu') + Sep + 'SID' + Sep + _('Số file') + Sep + _('Dung lượng (byte)') + Sep + _('Dung lượng') + Sep +
      _('% tổng') + Sep + _('Ghi chú'));
    for i := 0 to High(O.Rows) do
      with O.Rows[i] do
        L.Add(CsvField(Account, Sep) + Sep + CsvField(Sid, Sep) + Sep + IntToStr(Files) + Sep + IntToStr(Size) + Sep +
          CsvField(FmtSize(Size), Sep) + Sep + CsvField(FmtPct(IfThen(O.TotalSize > 0, Size * 100.0 / O.TotalSize, 0)), Sep) +
          Sep + IfThen(Orphan, _('tài khoản đã bị xoá (SID mồ côi)'), ''));
    L.WriteBOM := True;
    L.TextLineBreakStyle := tlbsCRLF;
    L.SaveToFile(FileName, TEncoding.UTF8);
  finally
    L.Free;
  end;
end;

end.
