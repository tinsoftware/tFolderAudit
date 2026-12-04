{ tFolderAudit – ô giới thiệu app khác của tinsoftware ở góc phải thanh trạng thái (quy ước chung app PC – TS-SKILL).
  Logo + tên app (chữ "t" đỏ, phần còn lại xanh) + câu giới thiệu ngắn; bấm = mở trang của app trên trình duyệt.
  Nhiều app thì xoay vòng; chuột phải ẩn / hiện (ghi nhớ trong cài đặt). Không gửi dữ liệu gì – chỉ mở liên kết khi bấm.
  Thêm app: thêm dòng vào SISTER_APPS + logo assets/brand/apps/<khoá>.svg (scripts/build-assets.sh). }
unit tfa_promo;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, ExtCtrls, Menus;

type
  TSisterApp = record
    Key: string;        // khoá logo: tài nguyên APP_<KEY>_<cỡ>
    Name: string;       // tên thật, VD tVideoAuto
    TagVi, TagEn: string;
    Url: string;        // trang giới thiệu / tải về
  end;

const
  SISTER_APPS: array[0..0] of TSisterApp = (
    (Key: 'TVIDEOAUTO'; Name: 'tVideoAuto';
     TagVi: 'Tải video HD & tự ghi livestream';
     TagEn: 'HD video downloader & auto livestream recorder';
     Url: 'https://tinsoftware.net/#tvideoauto')
  );

type
  { TPromoSlot }
  TPromoSlot = class(TCustomControl)
  private
    FIdx: Integer;
    FHover: Boolean;
    FLogo: TPicture;
    FTimer: TTimer;
    FOnHide: TNotifyEvent;
    FMenu: TPopupMenu;
    procedure LoadLogo;
    procedure Tick(Sender: TObject);
    procedure HideClick(Sender: TObject);
    function Tagline: string;
  protected
    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure Click; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { bề rộng vừa nội dung (tối đa MaxW – câu giới thiệu được cắt) }
    function PreferredWidth(MaxW: Integer): Integer;
    function HasApps: Boolean;
    property OnHideRequest: TNotifyEvent read FOnHide write FOnHide;
  end;

implementation

uses
  Types, Math, StrUtils, LCLType, tfa_ui, tfa_brand, tfa_assets, tfa_sys, tfa_i18n;

function AppAllowed(I: Integer): Boolean;
begin
  Result := not SameText(SISTER_APPS[I].Name, AppName);   // không tự giới thiệu chính mình
end;

constructor TPromoSlot.Create(AOwner: TComponent);
var
  mi: TMenuItem;
  i, n: Integer;
begin
  inherited Create(AOwner);
  FLogo := TPicture.Create;
  FIdx := -1;
  for i := 0 to High(SISTER_APPS) do
    if AppAllowed(i) then
    begin
      FIdx := i;
      Break;
    end;
  Cursor := crHandPoint;
  ShowHint := True;
  FMenu := TPopupMenu.Create(Self);
  mi := TMenuItem.Create(FMenu);
  mi.Caption := _('Ẩn ô giới thiệu app');
  mi.OnClick := @HideClick;
  FMenu.Items.Add(mi);
  PopupMenu := FMenu;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 30000;   // nhiều app: đổi sau mỗi 30 giây
  FTimer.OnTimer := @Tick;
  n := 0;
  for i := 0 to High(SISTER_APPS) do
    if AppAllowed(i) then
      Inc(n);
  FTimer.Enabled := n > 1;
  LoadLogo;
end;

destructor TPromoSlot.Destroy;
begin
  FLogo.Free;
  inherited Destroy;
end;

function TPromoSlot.HasApps: Boolean;
begin
  Result := FIdx >= 0;
end;

procedure TPromoSlot.LoadLogo;
var
  rs: TStream;
begin
  FLogo.Clear;
  if FIdx < 0 then
    Exit;
  rs := ResStream('APP_' + SISTER_APPS[FIdx].Key + '_' + IntToStr(IfThen(S(16) > 20, 32, IfThen(S(16) > 16, 20, 16))));
  if rs = nil then
    Exit;
  try
    try
      FLogo.LoadFromStreamWithFileExt(rs, 'png');
    except
      FLogo.Clear;
    end;
  finally
    rs.Free;
  end;
  Hint := Format(_('%s – %s'), [SISTER_APPS[FIdx].Name, Tagline]) + LineEnding +
    _('Ứng dụng khác của tinsoftware – bấm để mở trang giới thiệu') + LineEnding + SISTER_APPS[FIdx].Url;
end;

function TPromoSlot.Tagline: string;
begin
  if FIdx < 0 then
    Exit('');
  if IsVi then
    Result := SISTER_APPS[FIdx].TagVi
  else
    Result := SISTER_APPS[FIdx].TagEn;
end;

procedure TPromoSlot.Tick(Sender: TObject);
var
  n: Integer;
begin
  n := 0;
  repeat
    FIdx := (FIdx + 1) mod Length(SISTER_APPS);
    Inc(n);
  until AppAllowed(FIdx) or (n > Length(SISTER_APPS));
  LoadLogo;
  Invalidate;
end;

procedure TPromoSlot.HideClick(Sender: TObject);
begin
  if Assigned(FOnHide) then
    FOnHide(Self);
end;

function TPromoSlot.PreferredWidth(MaxW: Integer): Integer;
var
  bmp: TBitmap;
begin
  if FIdx < 0 then
    Exit(0);
  bmp := TBitmap.Create;   // đo trên bitmap riêng: chạy được cả khi ô chưa hiện
  try
    bmp.SetSize(4, 4);
    bmp.Canvas.Font.Name := UIFontHead;
    bmp.Canvas.Font.Style := [fsBold];
    bmp.Canvas.Font.Size := FS(9);
    Result := S(10) + S(16) + S(6) + bmp.Canvas.TextWidth(SISTER_APPS[FIdx].Name);
    bmp.Canvas.Font.Name := UIFontBody;
    bmp.Canvas.Font.Style := [fsUnderline];
    bmp.Canvas.Font.Size := FS(8);
    Result := Result + bmp.Canvas.TextWidth(' · ' + Tagline) + S(8) + S(14) + S(14);
  finally
    bmp.Free;
  end;
  if Result > MaxW then
    Result := MaxW;
end;

procedure TPromoSlot.Paint;
var
  x, ty, lg, rx: Integer;
  nm, tg: string;
  u: UnicodeString;
begin
  Canvas.Brush.Style := bsSolid;
  if FHover then
    Canvas.Brush.Color := HexToColor('#CBD5E1')
  else
    Canvas.Brush.Color := HexToColor('#E2E8F0');
  Canvas.FillRect(ClientRect);
  // vạch ngăn với phần trạng thái
  Canvas.Pen.Color := HexToColor('#CBD5E1');
  Canvas.Line(0, S(5), 0, Height - S(5));
  if FIdx < 0 then
    Exit;
  Canvas.Brush.Style := bsClear;
  x := S(10);
  lg := S(16);
  if FLogo.Graphic <> nil then
    Canvas.StretchDraw(Types.Rect(x, (Height - lg) div 2, x + lg, (Height - lg) div 2 + lg), FLogo.Graphic);
  x := x + lg + S(6);
  nm := SISTER_APPS[FIdx].Name;
  Canvas.Font.Name := UIFontHead;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Size := FS(9);
  ty := (Height - Canvas.TextHeight('Ag')) div 2;
  if Copy(nm, 1, 1) = 't' then
  begin
    Canvas.Font.Color := HexToColor(HexTLight);
    Canvas.TextOut(x, ty, 't');
    x := x + Canvas.TextWidth('t');
    nm := Copy(nm, 2, MaxInt);
  end;
  Canvas.Font.Color := HexToColor(HexBlue);
  Canvas.TextOut(x, ty, nm);
  x := x + Canvas.TextWidth(nm);
  // câu giới thiệu (cắt cho vừa) + biểu tượng mở liên kết
  rx := Width - S(10) - S(14) - S(6);
  Canvas.Font.Name := UIFontBody;
  Canvas.Font.Style := [];
  Canvas.Font.Size := FS(8);
  Canvas.Font.Color := ClrMuted;
  if FHover then
    Canvas.Font.Style := [fsUnderline];
  tg := ' · ' + Tagline;
  if x + Canvas.TextWidth(tg) > rx then
  begin
    u := UTF8Decode(tg);
    while (Length(u) > 4) and (x + Canvas.TextWidth(UTF8Encode(u) + '…') > rx) do
      SetLength(u, Length(u) - 1);
    tg := IfThen(Length(u) > 4, UTF8Encode(u) + '…', '');
  end;
  if tg <> '' then
    Canvas.TextOut(x, (Height - Canvas.TextHeight('Ag')) div 2, tg);
  DrawIcon(Canvas, 'external-link', 'D', Width - S(10) - S(14), (Height - S(14)) div 2, S(14));
end;

procedure TPromoSlot.MouseEnter;
begin
  inherited MouseEnter;
  FHover := True;
  Invalidate;
end;

procedure TPromoSlot.MouseLeave;
begin
  inherited MouseLeave;
  FHover := False;
  Invalidate;
end;

procedure TPromoSlot.Click;
begin
  inherited Click;
  if FIdx >= 0 then
    ShellOpen(SISTER_APPS[FIdx].Url);
end;

end.
