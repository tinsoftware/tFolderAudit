{ tFolderAudit – xuất sơ đồ cây thư mục dạng văn bản (giống lệnh "tree" của Windows: tree /A, tree /F).
  Dựng từ kết quả quét trong bộ nhớ – không đọc lại ổ đĩa. Dùng chung cho giao diện và dòng lệnh. }
unit tfa_treetxt;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tfa_model;

type
  TTreeTxtOptions = record
    Ascii: Boolean;       // ký tự ASCII như tree /A (+--- \--- |); tắt = ký tự kẻ khung (├─── └─── │)
    Files: Boolean;       // liệt kê cả file như tree /F
    MaxDepth: Integer;    // số cấp tối đa dưới thư mục gốc (0 = tất cả)
    ShowSize: Boolean;    // ghi dung lượng sau tên
    BySize: Boolean;      // sắp xếp theo dung lượng giảm dần (tắt = theo tên như tree)
    Header: Boolean;      // dòng đầu: thư mục, thời điểm quét, số thư mục / file
  end;

function DefaultTreeTxtOptions: TTreeTxtOptions;
{ Ghi sơ đồ vào Lines; trả về số dòng thư mục + file đã ghi (không tính dòng đầu). }
function BuildTreeText(Root: TDirNode; const O: TTreeTxtOptions; ScanTime: TDateTime; Lines: TStrings): Integer;
{ Lưu văn bản UTF-8 có BOM (Notepad đọc đúng tiếng Việt), xuống dòng CRLF. }
procedure SaveTreeText(Lines: TStrings; const FileName: string);

implementation

uses
  StrUtils, tfa_fmt, tfa_i18n;

function DefaultTreeTxtOptions: TTreeTxtOptions;
begin
  Result.Ascii := True;
  Result.Files := False;
  Result.MaxDepth := 0;
  Result.ShowSize := False;
  Result.BySize := False;
  Result.Header := True;
end;

type
  TDirArr = array of TDirNode;
  TIdxArr = array of Integer;

function SortedDirs(D: TDirNode; BySize: Boolean): TDirArr;
var
  i, j: Integer;
  t: TDirNode;
  sw: Boolean;
begin
  SetLength(Result, D.DirCount);
  for i := 0 to D.DirCount - 1 do
    Result[i] := D.Dirs[i];
  // sắp xếp chèn – số thư mục con mỗi cấp thường nhỏ
  for i := 1 to High(Result) do
  begin
    t := Result[i];
    j := i - 1;
    while j >= 0 do
    begin
      if BySize then
        sw := Result[j].TotalSize < t.TotalSize
      else
        sw := CompareText(Result[j].Name, t.Name) > 0;
      if not sw then
        Break;
      Result[j + 1] := Result[j];
      Dec(j);
    end;
    Result[j + 1] := t;
  end;
end;

function SortedFiles(D: TDirNode; BySize: Boolean): TIdxArr;
var
  i, j, n, t: Integer;
  sw: Boolean;
begin
  SetLength(Result, D.FileCount);
  n := 0;
  for i := 0 to D.FileCount - 1 do
    if not D.Files[i].Deleted then
    begin
      Result[n] := i;
      Inc(n);
    end;
  SetLength(Result, n);
  for i := 1 to n - 1 do
  begin
    t := Result[i];
    j := i - 1;
    while j >= 0 do
    begin
      if BySize then
        sw := D.Files[Result[j]].Size < D.Files[t].Size
      else
        sw := CompareText(D.Files[Result[j]].Name, D.Files[t].Name) > 0;
      if not sw then
        Break;
      Result[j + 1] := Result[j];
      Dec(j);
    end;
    Result[j + 1] := t;
  end;
end;

function BuildTreeText(Root: TDirNode; const O: TTreeTxtOptions; ScanTime: TDateTime; Lines: TStrings): Integer;
var
  sBar, sSpace, sTee, sLast: string;
  cnt: Integer;

  function Sz(B: Int64): string;
  begin
    if O.ShowSize then
      Result := '  [' + FmtSize(B) + ']'
    else
      Result := '';
  end;

  procedure Walk(D: TDirNode; const Prefix: string; Level: Integer);
  var
    ds: TDirArr;
    fs: TIdxArr;
    i: Integer;
    fp: string;
    stop: Boolean;
  begin
    stop := (O.MaxDepth > 0) and (Level >= O.MaxDepth);
    if stop then
      ds := nil
    else
      ds := SortedDirs(D, O.BySize);
    // file đứng trước thư mục con (như tree /F); cột kẻ dọc nếu còn thư mục con phía dưới
    if O.Files and not stop then
    begin
      fs := SortedFiles(D, O.BySize);
      if Length(ds) > 0 then
        fp := Prefix + sBar
      else
        fp := Prefix + sSpace;
      for i := 0 to High(fs) do
      begin
        Lines.Add(fp + D.Files[fs[i]].Name + Sz(D.Files[fs[i]].Size));
        Inc(cnt);
      end;
      if Length(fs) > 0 then
        Lines.Add(TrimRight(fp));
    end;
    for i := 0 to High(ds) do
    begin
      if i = High(ds) then
      begin
        Lines.Add(Prefix + sLast + ds[i].Name + Sz(ds[i].TotalSize) +
          // cắt theo số cấp: báo còn nhánh bên dưới
          IfThen((O.MaxDepth > 0) and (Level + 1 >= O.MaxDepth) and (ds[i].DirCount > 0), '  …', ''));
        Inc(cnt);
        Walk(ds[i], Prefix + sSpace, Level + 1);
      end
      else
      begin
        Lines.Add(Prefix + sTee + ds[i].Name + Sz(ds[i].TotalSize) +
          IfThen((O.MaxDepth > 0) and (Level + 1 >= O.MaxDepth) and (ds[i].DirCount > 0), '  …', ''));
        Inc(cnt);
        Walk(ds[i], Prefix + sBar, Level + 1);
      end;
    end;
  end;

begin
  cnt := 0;
  if O.Ascii then
  begin
    sBar := '|   ';
    sSpace := '    ';
    sTee := '+---';
    sLast := '\---';
  end
  else
  begin
    sBar := '│   ';
    sSpace := '    ';
    sTee := '├───';
    sLast := '└───';
  end;
  Lines.BeginUpdate;
  try
    if O.Header then
    begin
      Lines.Add(Format(_('Sơ đồ cây thư mục – %s'), [Root.FullPath]));
      Lines.Add(Format(_('Quét lúc %s · %s thư mục · %s file · %s'),
        [FormatDateTime('dd"/"mm"/"yyyy hh:nn', ScanTime), FmtInt(Root.TotalDirs), FmtInt(Root.TotalFiles),
        FmtSize(Root.TotalSize)]));
      if O.MaxDepth > 0 then
        Lines.Add(Format(_('Hiện tối đa %d cấp (… = còn thư mục con)'), [O.MaxDepth]));
      Lines.Add('');
    end;
    Lines.Add(Root.FullPath + Sz(Root.TotalSize));
    Walk(Root, '', 0);
  finally
    Lines.EndUpdate;
  end;
  Result := cnt;
end;

procedure SaveTreeText(Lines: TStrings; const FileName: string);
var
  fs: TFileStream;
  s: string;
const
  BOM: array[0..2] of Byte = ($EF, $BB, $BF);
begin
  s := StringReplace(Lines.Text, LineEnding, #13#10, [rfReplaceAll]);
  fs := TFileStream.Create(FileName, fmCreate);
  try
    fs.WriteBuffer(BOM, 3);
    if s <> '' then
      fs.WriteBuffer(s[1], Length(s));
  finally
    fs.Free;
  end;
end;

end.
