{ tFolderAudit – mô hình cây thư mục sau khi quét.
  Mỗi thư mục là một TDirNode; file nằm trong mảng Files của thư mục chứa nó.
  Trong lúc quét, mỗi thư mục chỉ do MỘT luồng ghi (luồng đang liệt kê thư mục đó),
  nên không cần khoá khi thêm con. Tổng cộng (Total*) tính một lần sau khi quét xong. }
unit tfa_model;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TFileItem = record
    Name: string;        // UTF-8
    Size: Int64;         // dung lượng thật
    Alloc: Int64;        // dung lượng chiếm trên đĩa (AllocationSize)
    MTime: TDateTime;    // giờ địa phương
    Attr: LongWord;
    Deleted: Boolean;    // đã xoá trong phiên này (giữ chỗ để chỉ số không lệch)
  end;
  PFileItem = ^TFileItem;

  TDirFlag = (dfDenied, dfError, dfReparse, dfPartial);
  TDirFlags = set of TDirFlag;

  { TDirNode }

  TDirNode = class
  public
    Name: string;            // gốc: đường dẫn đầy đủ; con: tên thư mục
    Parent: TDirNode;
    Dirs: array of TDirNode;
    DirCount: Integer;
    Files: array of TFileItem;
    FileCount: Integer;      // số phần tử dùng trong Files (kể cả đã xoá)
    DeletedFiles: Integer;
    MTime: TDateTime;
    Attr: LongWord;
    Flags: TDirFlags;
    ErrorCode: LongWord;
    // file nằm trực tiếp trong thư mục
    OwnSize, OwnAlloc: Int64;
    OwnFiles: Int64;
    // cả nhánh
    TotalSize, TotalAlloc: Int64;
    TotalFiles, TotalDirs: Int64;
    NewestMTime: TDateTime;
    DeniedCount: Int64;      // số thư mục không đọc được trong nhánh
    Virtual: Boolean;        // gốc ảo của bộ nguồn quét (quét nhiều nguồn): Name = tên bộ, con = đường dẫn đầy đủ từng nguồn
    constructor Create(const AName: string; AParent: TDirNode);
    destructor Destroy; override;
    function AddDir(const AName: string): TDirNode;
    procedure AddFile(const AName: string; ASize, AAlloc: Int64; AMTime: TDateTime; AAttr: LongWord);
    function FullPath: string;
    function FilePath(Index: Integer): string;
    function Depth: Integer;
    function IsRoot: Boolean;
    function IsVirtual: Boolean;
    { là gốc của một nguồn (gốc thật, hoặc nhánh cấp 1 của gốc ảo) }
    function IsSourceRoot: Boolean;
    function LiveFileCount: Integer;
    { k-th file chưa xoá (0-based) → chỉ số trong Files }
    function LiveFileIndex(K: Integer): Integer;
    procedure Aggregate;
    { cập nhật tổng của các thư mục cha sau khi xoá / quét lại }
    procedure ApplyDelta(dSize, dAlloc, dFiles, dDirs, dDenied: Int64);
    { xoá thư mục con khỏi mô hình (giải phóng) và trừ tổng }
    procedure RemoveChildDir(Child: TDirNode);
    procedure MarkFileDeleted(Index: Integer);
    { thay nội dung bằng kết quả quét mới (Src bị lấy hết con, Src vẫn phải Free) }
    procedure TakeContentFrom(Src: TDirNode);
  end;

  TDirNodeArray = array of TDirNode;

  TDirVisitor = procedure(Node: TDirNode; Data: Pointer);

procedure WalkDirs(Root: TDirNode; Visit: TDirVisitor; Data: Pointer);

implementation

constructor TDirNode.Create(const AName: string; AParent: TDirNode);
begin
  inherited Create;
  Name := AName;
  Parent := AParent;
end;

destructor TDirNode.Destroy;
var
  i: Integer;
begin
  for i := 0 to DirCount - 1 do
    Dirs[i].Free;
  inherited Destroy;
end;

function TDirNode.AddDir(const AName: string): TDirNode;
begin
  if DirCount = Length(Dirs) then
    if DirCount < 4 then
      SetLength(Dirs, 4)
    else
      SetLength(Dirs, DirCount * 2);
  Result := TDirNode.Create(AName, Self);
  Dirs[DirCount] := Result;
  Inc(DirCount);
end;

procedure TDirNode.AddFile(const AName: string; ASize, AAlloc: Int64; AMTime: TDateTime; AAttr: LongWord);
begin
  if FileCount = Length(Files) then
    if FileCount < 8 then
      SetLength(Files, 8)
    else
      SetLength(Files, FileCount * 2);
  with Files[FileCount] do
  begin
    Name := AName;
    Size := ASize;
    Alloc := AAlloc;
    MTime := AMTime;
    Attr := AAttr;
    Deleted := False;
  end;
  Inc(FileCount);
end;

function TDirNode.IsVirtual: Boolean;
begin
  Result := Virtual;
end;

function TDirNode.IsSourceRoot: Boolean;
begin
  Result := ((Parent = nil) and not Virtual) or ((Parent <> nil) and Parent.Virtual);
end;

{ nối đường dẫn; nguồn từ xa (ftp://, sftp://, onedrive://…) luôn dùng / }
function JoinNodePath(const P, AName: string): string;
begin
  if Pos('://', P) > 0 then
  begin
    if (P <> '') and (P[Length(P)] = '/') then
      Result := P + AName
    else
      Result := P + '/' + AName;
  end
  else
    Result := IncludeTrailingPathDelimiter(P) + AName;
end;

function TDirNode.FullPath: string;
begin
  if (Parent = nil) or Parent.Virtual then
    Result := Name
  else
    Result := JoinNodePath(Parent.FullPath, Name);
end;

function TDirNode.FilePath(Index: Integer): string;
begin
  Result := JoinNodePath(FullPath, Files[Index].Name);
end;

function TDirNode.Depth: Integer;
var
  p: TDirNode;
begin
  Result := 0;
  p := Parent;
  while p <> nil do
  begin
    Inc(Result);
    p := p.Parent;
  end;
end;

function TDirNode.IsRoot: Boolean;
begin
  Result := Parent = nil;
end;

function TDirNode.LiveFileCount: Integer;
begin
  Result := FileCount - DeletedFiles;
end;

function TDirNode.LiveFileIndex(K: Integer): Integer;
var
  i: Integer;
begin
  if DeletedFiles = 0 then
    Exit(K);
  for i := 0 to FileCount - 1 do
    if not Files[i].Deleted then
    begin
      if K = 0 then
        Exit(i);
      Dec(K);
    end;
  Result := -1;
end;

procedure TDirNode.Aggregate;
var
  i: Integer;
  c: TDirNode;
begin
  // trim bộ đệm thừa sau khi quét để tiết kiệm RAM
  if Length(Files) > FileCount then
    SetLength(Files, FileCount);
  if Length(Dirs) > DirCount then
    SetLength(Dirs, DirCount);
  OwnSize := 0;
  OwnAlloc := 0;
  OwnFiles := 0;
  NewestMTime := 0;
  for i := 0 to FileCount - 1 do
    with Files[i] do
      if not Deleted then
      begin
        Inc(OwnSize, Size);
        Inc(OwnAlloc, Alloc);
        Inc(OwnFiles);
        if MTime > NewestMTime then
          NewestMTime := MTime;
      end;
  TotalSize := OwnSize;
  TotalAlloc := OwnAlloc;
  TotalFiles := OwnFiles;
  TotalDirs := DirCount;
  if dfDenied in Flags then
    DeniedCount := 1
  else
    DeniedCount := 0;
  for i := 0 to DirCount - 1 do
  begin
    c := Dirs[i];
    c.Aggregate;
    Inc(TotalSize, c.TotalSize);
    Inc(TotalAlloc, c.TotalAlloc);
    Inc(TotalFiles, c.TotalFiles);
    Inc(TotalDirs, c.TotalDirs);
    Inc(DeniedCount, c.DeniedCount);
    if c.NewestMTime > NewestMTime then
      NewestMTime := c.NewestMTime;
  end;
  if NewestMTime = 0 then
    NewestMTime := MTime;
end;

procedure TDirNode.ApplyDelta(dSize, dAlloc, dFiles, dDirs, dDenied: Int64);
var
  p: TDirNode;
begin
  p := Self;
  while p <> nil do
  begin
    Inc(p.TotalSize, dSize);
    Inc(p.TotalAlloc, dAlloc);
    Inc(p.TotalFiles, dFiles);
    Inc(p.TotalDirs, dDirs);
    Inc(p.DeniedCount, dDenied);
    p := p.Parent;
  end;
end;

procedure TDirNode.RemoveChildDir(Child: TDirNode);
var
  i, j: Integer;
begin
  for i := 0 to DirCount - 1 do
    if Dirs[i] = Child then
    begin
      for j := i to DirCount - 2 do
        Dirs[j] := Dirs[j + 1];
      Dec(DirCount);
      Dirs[DirCount] := nil;
      ApplyDelta(-Child.TotalSize, -Child.TotalAlloc, -Child.TotalFiles,
        -(Child.TotalDirs + 1), -Child.DeniedCount);
      Child.Free;
      Exit;
    end;
end;

procedure TDirNode.MarkFileDeleted(Index: Integer);
begin
  if (Index < 0) or (Index >= FileCount) or Files[Index].Deleted then
    Exit;
  with Files[Index] do
  begin
    Deleted := True;
    Dec(OwnSize, Size);
    Dec(OwnAlloc, Alloc);
    Dec(OwnFiles);
    ApplyDelta(-Size, -Alloc, -1, 0, 0);
  end;
  Inc(DeletedFiles);
end;

procedure TDirNode.TakeContentFrom(Src: TDirNode);
var
  i: Integer;
  oSize, oAlloc, oFiles, oDirs, oDenied: Int64;
begin
  oSize := TotalSize;
  oAlloc := TotalAlloc;
  oFiles := TotalFiles;
  oDirs := TotalDirs;
  oDenied := DeniedCount;
  for i := 0 to DirCount - 1 do
    Dirs[i].Free;
  Dirs := Src.Dirs;
  DirCount := Src.DirCount;
  for i := 0 to DirCount - 1 do
    Dirs[i].Parent := Self;
  Files := Src.Files;
  FileCount := Src.FileCount;
  DeletedFiles := Src.DeletedFiles;
  Flags := Src.Flags;
  ErrorCode := Src.ErrorCode;
  MTime := Src.MTime;
  Src.Dirs := nil;
  Src.DirCount := 0;
  Src.Files := nil;
  Src.FileCount := 0;
  Aggregate;
  if Parent <> nil then
    Parent.ApplyDelta(TotalSize - oSize, TotalAlloc - oAlloc, TotalFiles - oFiles,
      TotalDirs - oDirs, DeniedCount - oDenied);
end;

procedure WalkDirs(Root: TDirNode; Visit: TDirVisitor; Data: Pointer);
var
  i: Integer;
begin
  if Root = nil then
    Exit;
  Visit(Root, Data);
  for i := 0 to Root.DirCount - 1 do
    WalkDirs(Root.Dirs[i], Visit, Data);
end;

end.
