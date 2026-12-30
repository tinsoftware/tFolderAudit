{ tFolderAudit – giữ việc dài / dịch vụ nền khi dựng lại cửa sổ chính (đổi ngôn ngữ / cỡ chữ áp dụng ngay, không mở lại app).

  Cửa sổ chính dựng lại giao diện trong cùng tiến trình (TMainForm.RebuildUI): huỷ mọi panel rồi tạo lại theo ngôn ngữ /
  cỡ chữ mới. Panel nào đang sở hữu việc dài (luồng đọc quyền, tìm trùng, sao chép, sắp xếp, so sánh, chuyển máy chủ…),
  dữ liệu chỉ có trong bộ nhớ (kết quả đang xem) hay dịch vụ (theo dõi thư mục) thì KHÔNG dừng:
    - destructor: nếu SvcRebuilding → gói luồng + dữ liệu vào một đối tượng, SvcPark(khoá, đối tượng), gán nil trường;
    - constructor: SvcTake(khoá) <> nil → nhận lại (không tạo luồng mới), hiện lại kết quả.
  Đối tượng gói tự dừng / giải phóng trong destructor của nó – nếu panel mới không nhận (lỗi giữa chừng), SvcDropAll cuối
  lượt dựng lại dừng đúng cách, không rò.

  Luồng trong gói: OnTerminate của luồng trỏ vào panel cũ (sắp huỷ) → Hold đổi sang TSvcThreadPark.ThDone (chỉ ghi nhận
  "đã xong"); panel mới gọi Release(@ThreadDone) để trỏ lại về mình – nếu luồng đã xong trong lúc dựng lại (ThDone đã chạy)
  thì Release trả Done = True và panel tự gọi ThreadDone. Lõi không phụ thuộc LCL. }
unit tfa_services;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  { gói chung: một luồng (có thể nil) – lớp con thêm dữ liệu của panel. Không được nhận lại → StopThread + WaitFor + Free }
  TSvcThreadPark = class
  public
    Th: TThread;
    Done: Boolean;     // luồng đã xong (OnTerminate) trong lúc nằm trong kho
    procedure ThDone(Sender: TObject);
    { giữ luồng ATh (nil được): OnTerminate → ThDone }
    procedure Hold(ATh: TThread);
    { trả luồng cho panel mới: OnTerminate → AOnDone; ADone = luồng đã xong trong kho (panel tự gọi AOnDone) }
    function Release(AOnDone: TNotifyEvent; out ADone: Boolean): TThread;
    { dừng luồng (mặc định Terminate) – lớp con đặt cờ huỷ riêng của luồng }
    procedure StopThread; virtual;
    destructor Destroy; override;
  end;

var
  { đang dựng lại cửa sổ chính: panel cất việc / dữ liệu (SvcPark) thay vì dừng / giải phóng }
  SvcRebuilding: Boolean = False;

{ cất Obj dưới khoá Key (đã có thì giải phóng bản cũ) – Obj = nil thì bỏ qua }
procedure SvcPark(const Key: string; Obj: TObject);
{ lấy lại (và gỡ khỏi kho) – không có thì nil }
function SvcTake(const Key: string): TObject;
{ số đối tượng đang cất (kiểm tra) }
function SvcParkedCount: Integer;
{ giải phóng mọi đối tượng chưa được nhận – cuối lượt dựng lại; trả về số đã giải phóng }
function SvcDropAll: Integer;

implementation

var
  GPark: TStringList = nil;

procedure TSvcThreadPark.ThDone(Sender: TObject);
begin
  Done := True;
end;

procedure TSvcThreadPark.Hold(ATh: TThread);
begin
  Th := ATh;
  Done := False;
  if Th <> nil then
    Th.OnTerminate := @ThDone;
end;

function TSvcThreadPark.Release(AOnDone: TNotifyEvent; out ADone: Boolean): TThread;
begin
  Result := Th;
  ADone := False;
  if Result <> nil then
  begin
    Result.OnTerminate := AOnDone;
    ADone := Done;
  end;
  Th := nil;
end;

procedure TSvcThreadPark.StopThread;
begin
  Th.Terminate;
end;

destructor TSvcThreadPark.Destroy;
begin
  if Th <> nil then
  begin
    StopThread;
    Th.WaitFor;
    FreeAndNil(Th);
  end;
  inherited Destroy;
end;

procedure SvcPark(const Key: string; Obj: TObject);
var
  i: Integer;
begin
  if Obj = nil then
    Exit;
  if GPark = nil then
  begin
    GPark := TStringList.Create;
    GPark.Sorted := True;
    GPark.CaseSensitive := True;
  end;
  i := GPark.IndexOf(Key);
  if i >= 0 then
  begin
    GPark.Objects[i].Free;
    GPark.Objects[i] := Obj;
  end
  else
    GPark.AddObject(Key, Obj);
end;

function SvcTake(const Key: string): TObject;
var
  i: Integer;
begin
  Result := nil;
  if GPark = nil then
    Exit;
  i := GPark.IndexOf(Key);
  if i < 0 then
    Exit;
  Result := GPark.Objects[i];
  GPark.Delete(i);
end;

function SvcParkedCount: Integer;
begin
  if GPark = nil then
    Result := 0
  else
    Result := GPark.Count;
end;

function SvcDropAll: Integer;
var
  i: Integer;
begin
  Result := 0;
  if GPark = nil then
    Exit;
  for i := GPark.Count - 1 downto 0 do
  begin
    try
      GPark.Objects[i].Free;
    except
    end;
    Inc(Result);
  end;
  GPark.Clear;
end;

finalization
  SvcDropAll;
  FreeAndNil(GPark);
end.
