{ tFolderAudit – bộ nguồn quét (quét nhiều nguồn – PRO).
  Một bộ = tên + danh sách thư mục / ổ / chia sẻ mạng; quét chung thành MỘT cây (gốc ảo, mỗi nguồn một nhánh cấp 1).
  Lưu ở <thư mục cấu hình>/sources.ini, mục [set:<tên>], khoá paths (ngăn cách |). Không phụ thuộc LCL. }
unit tfa_sources;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TSourceSet = record
    Name: string;
    Paths: TStringArray;
  end;

function SourcesFile: string;
function ListSourceSets: TStringList;
function LoadSourceSet(const AName: string; out S: TSourceSet): Boolean;
procedure SaveSourceSet(const S: TSourceSet);
procedure DeleteSourceSet(const AName: string);
{ "a|b|c" → mảng, bỏ ô trống & trùng }
function SplitSources(const S: string): TStringArray;
function JoinSources(const P: TStringArray): string;
{ tên ngắn của từng nguồn (đặt tên báo cáo riêng): \\fs01\Data → fs01-Data · D:\Projects → Projects · D:\ → D;
  trùng tên thì thêm (2), (3)… }
function SourceTitles(const P: array of string): TStringArray;
{ bảng nhóm dữ liệu "nguồn = tên ngắn; …" cho báo cáo tổng + từng nguồn }
function SourcesUnitSpec(const P: array of string): string;
{ đường dẫn quét có nhiều nguồn không (chứa |) }
function IsMultiSource(const S: string): Boolean;
{ đọc danh sách nguồn từ tệp chữ / CSV (VD tNetKit › Xuất chia sẻ cho tFolderAudit): mỗi dòng một nguồn, cột đầu
  (tách bằng ; , hoặc tab, bỏ ngoặc kép) là \\máy\chia sẻ, ổ đĩa hoặc /đường/dẫn; bỏ dòng tiêu đề, dòng # và trùng }
function ReadSourceList(const FileName: string): TStringArray;

implementation

uses
  IniFiles, tfa_profiles;

function LooksLikeSource(const P: string): Boolean;
begin
  Result := (Copy(P, 1, 2) = '\\') or (Copy(P, 1, 2) = '//') or (Copy(P, 1, 1) = '/') or
    ((Length(P) >= 2) and (P[2] = ':') and (UpCase(P[1]) in ['A'..'Z'])) or (Pos('://', P) > 0);
end;

function ReadSourceList(const FileName: string): TStringArray;
var
  l: TStringList;
  i, k: Integer;
  ln, cell: string;
begin
  Result := nil;
  l := TStringList.Create;
  try
    l.LoadFromFile(FileName);
    for i := 0 to l.Count - 1 do
    begin
      ln := Trim(l[i]);
      if (i = 0) and (Copy(ln, 1, 3) = #$EF#$BB#$BF) then
        Delete(ln, 1, 3);
      if (ln = '') or (ln[1] = '#') then
        Continue;
      cell := ln;
      if (cell <> '') and (cell[1] = '"') then
      begin
        k := Pos('"', Copy(cell, 2, MaxInt));
        if k > 0 then
          cell := Copy(cell, 2, k - 1);
      end
      else
      begin
        k := Pos(';', cell);
        if (k = 0) or ((Pos(#9, cell) > 0) and (Pos(#9, cell) < k)) then
          k := Pos(#9, cell);
        if k = 0 then
          k := Pos(',', cell);
        if k > 0 then
          cell := Copy(cell, 1, k - 1);
      end;
      cell := Trim(cell);
      if LooksLikeSource(cell) then
        ln := cell
      else
        Continue;   // dòng tiêu đề / dòng không phải đường dẫn
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := ln;
    end;
  finally
    l.Free;
  end;
  Result := SplitSources(JoinSources(Result));   // bỏ trùng
end;

function SourcesFile: string;
begin
  Result := ConfigDir + 'sources.ini';
end;

function SplitSources(const S: string): TStringArray;
var
  parts: TStringArray;
  p, q: string;
  dup: Boolean;
begin
  Result := nil;
  parts := S.Split(['|', #10, #13]);
  for p in parts do
  begin
    if Trim(p) = '' then
      Continue;
    dup := False;
    for q in Result do
      if SameText(q, Trim(p)) then
        dup := True;
    if dup then
      Continue;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := Trim(p);
  end;
end;

function JoinSources(const P: TStringArray): string;
begin
  Result := string.Join('|', P);
end;

function SourceTitles(const P: array of string): TStringArray;
var
  i, k, n: Integer;
  t, x: string;
  parts: TStringArray;
begin
  SetLength(Result, Length(P));
  for i := 0 to High(P) do
  begin
    x := StringReplace(Trim(P[i]), '/', '\', [rfReplaceAll]);
    while (Length(x) > 1) and (x[Length(x)] = '\') do
      SetLength(x, Length(x) - 1);
    if Copy(x, 1, 2) = '\\' then
    begin
      parts := Copy(x, 3, MaxInt).Split(['\']);
      if Length(parts) >= 2 then
        t := parts[0] + '-' + parts[High(parts)]
      else
        t := Copy(x, 3, MaxInt);
    end
    else
    begin
      t := x;
      k := LastDelimiter('\', t);
      if k > 0 then
        t := Copy(t, k + 1, MaxInt);
      t := StringReplace(t, ':', '', [rfReplaceAll]);
    end;
    t := StringReplace(StringReplace(StringReplace(t, ';', ' ', [rfReplaceAll]), '=', ' ', [rfReplaceAll]), '|', ' ', [rfReplaceAll]);
    if Trim(t) = '' then
      t := 'Nguon';
    Result[i] := Trim(t);
  end;
  for i := 1 to High(Result) do
  begin
    n := 1;
    for k := 0 to i - 1 do
      if SameText(Result[k], Result[i]) or SameText(Copy(Result[k], 1, Length(Result[i]) + 2), Result[i] + ' (') then
        Inc(n);
    if n > 1 then
      Result[i] := Result[i] + ' (' + IntToStr(n) + ')';
  end;
end;

function SourcesUnitSpec(const P: array of string): string;
var
  t: TStringArray;
  i: Integer;
begin
  t := SourceTitles(P);
  Result := '';
  for i := 0 to High(P) do
  begin
    if Result <> '' then
      Result := Result + '; ';
    Result := Result + P[i] + ' = ' + t[i];
  end;
end;

function IsMultiSource(const S: string): Boolean;
begin
  Result := Pos('|', S) > 0;
end;

function ListSourceSets: TStringList;
var
  ini: TIniFile;
  secs: TStringList;
  i: Integer;
begin
  Result := TStringList.Create;
  if not FileExists(SourcesFile) then
    Exit;
  ini := TIniFile.Create(SourcesFile);
  secs := TStringList.Create;
  try
    ini.ReadSections(secs);
    for i := 0 to secs.Count - 1 do
      if Copy(secs[i], 1, 4) = 'set:' then
        Result.Add(Copy(secs[i], 5, MaxInt));
  finally
    secs.Free;
    ini.Free;
  end;
  Result.Sort;
end;

function LoadSourceSet(const AName: string; out S: TSourceSet): Boolean;
var
  ini: TIniFile;
  l: TStringList;
  i: Integer;
begin
  S := Default(TSourceSet);
  Result := False;
  if not FileExists(SourcesFile) then
    Exit;
  l := ListSourceSets;
  ini := TIniFile.Create(SourcesFile);
  try
    for i := 0 to l.Count - 1 do
      if SameText(l[i], AName) then
      begin
        S.Name := l[i];
        S.Paths := SplitSources(ini.ReadString('set:' + l[i], 'paths', ''));
        Result := True;
        Break;
      end;
  finally
    ini.Free;
    l.Free;
  end;
end;

procedure SaveSourceSet(const S: TSourceSet);
var
  ini: TIniFile;
begin
  ForceDirectories(ExtractFileDir(SourcesFile));
  ini := TIniFile.Create(SourcesFile);
  try
    ini.WriteString('set:' + S.Name, 'paths', JoinSources(S.Paths));
    ini.UpdateFile;
  finally
    ini.Free;
  end;
end;

procedure DeleteSourceSet(const AName: string);
var
  ini: TIniFile;
begin
  if not FileExists(SourcesFile) then
    Exit;
  ini := TIniFile.Create(SourcesFile);
  try
    ini.EraseSection('set:' + AName);
    ini.UpdateFile;
  finally
    ini.Free;
  end;
end;

end.
