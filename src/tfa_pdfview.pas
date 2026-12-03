{ tFolderAudit – khung xem trước báo cáo: vẽ lại lệnh vẽ của bản PDF (tfa_pdf.BuildPdfPreview) lên màn hình,
  các trang xếp dọc như trình đọc PDF, phóng to / thu nhỏ, "Vừa khung". Phông nhúng trong báo cáo được nạp
  riêng cho tiến trình (Windows: AddFontResourceEx FR_PRIVATE) để chữ trên màn hình giống bản xuất. }
unit tfa_pdfview;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, Forms, ExtCtrls, StdCtrls, tfa_pdf;

type
  { TPdfPreviewView }

  TPdfPreviewView = class(TCustomPanel)
  private
    FBar: TPanel;
    FLblPage: TLabel;
    FCbZoom: TComboBox;
    FBtnOpen: TButton;
    FBox: TScrollBox;
    FPaint: TPaintBox;
    FPreview: TPdfPreview;
    FMessage: string;
    FZoom: Integer;          // 0 = vừa chiều ngang khung; còn lại = phần trăm (100 = đúng cỡ thật)
    FImgs: array[0..1] of TPicture;
    FFonts: array[0..3] of string;
    FOnOpen: TNotifyEvent;
    procedure PaintPages(Sender: TObject);
    procedure ZoomChange(Sender: TObject);
    procedure BoxResize(Sender: TObject);
    procedure OpenClick(Sender: TObject);
    procedure Relayout;
    function Scale: Double;    // pixel / mm
    function PageTop(I: Integer): Integer;
    procedure UpdatePageLabel;
    procedure BoxScroll(Sender: TObject);
    procedure LoadAssets;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { nhận bản xem trước (khung giữ & giải phóng); nil + Msg = hiện thông báo thay cho trang }
    procedure SetPreview(P: TPdfPreview; const Msg: string = '');
    procedure ShowMessageText(const Msg: string);
    property OnOpenExternal: TNotifyEvent read FOnOpen write FOnOpen;
    property OpenButton: TButton read FBtnOpen;
  end;

{ nạp phông .ttf cho riêng tiến trình (để vẽ chữ trên màn hình); an toàn khi gọi nhiều lần }
procedure RegisterPrivateFont(const FileName: string);

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  Types, Math, LCLIntf, LCLType, tfa_ui, tfa_i18n;

const
  PtToMm = 0.352778;
  GAP = 14;      // khoảng cách giữa các trang (px)

var
  Registered: TStringList = nil;

{$IFDEF WINDOWS}
function AddFontResourceExW(name: PWideChar; fl: DWORD; res: Pointer): Integer; stdcall;
  external 'gdi32.dll' name 'AddFontResourceExW';
{$ENDIF}

procedure RegisterPrivateFont(const FileName: string);
begin
  if (FileName = '') or not FileExists(FileName) then
    Exit;
  if Registered = nil then
  begin
    Registered := TStringList.Create;
    Registered.Sorted := True;
    Registered.CaseSensitive := False;
  end;
  if Registered.IndexOf(FileName) >= 0 then
    Exit;
  Registered.Add(FileName);
  {$IFDEF WINDOWS}
  AddFontResourceExW(PWideChar(UnicodeString(FileName)), $10 {FR_PRIVATE}, nil);
  {$ENDIF}
end;

{ $RRGGBB (PDF) → TColor ($BBGGRR) }
function RgbToColor(C: LongWord): TColor;
begin
  Result := TColor(((C and $FF) shl 16) or (C and $FF00) or ((C shr 16) and $FF));
end;

{ TPdfPreviewView }

constructor TPdfPreviewView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BevelOuter := bvNone;
  Color := $00E9E4DF;   // xám nhạt như trình đọc PDF
  FZoom := 0;

  FBar := TPanel.Create(Self);
  FBar.Parent := Self;
  FBar.Align := alTop;
  FBar.Height := S(36);
  FBar.BevelOuter := bvNone;
  FBar.Color := clWhite;

  FLblPage := TLabel.Create(Self);
  FLblPage.Parent := FBar;
  FLblPage.Left := S(10);
  FLblPage.Top := S(10);
  FLblPage.Font.Color := ClrMuted;
  FLblPage.Caption := _('Xem trước');

  FCbZoom := TComboBox.Create(Self);
  FCbZoom.Parent := FBar;
  FCbZoom.Style := csDropDownList;
  FCbZoom.Items.Add(_('Vừa khung'));
  FCbZoom.Items.Add('50%');
  FCbZoom.Items.Add('75%');
  FCbZoom.Items.Add('100%');
  FCbZoom.Items.Add('150%');
  FCbZoom.ItemIndex := 0;
  FCbZoom.Width := S(110);
  FCbZoom.Anchors := [akTop, akRight];
  FCbZoom.Top := S(5);
  FCbZoom.OnChange := @ZoomChange;

  FBtnOpen := TButton.Create(Self);
  FBtnOpen.Parent := FBar;
  FBtnOpen.Caption := _('Mở trên trình duyệt');
  FBtnOpen.Anchors := [akTop, akRight];
  FBtnOpen.Top := S(4);
  FBtnOpen.Height := S(28);
  FBtnOpen.Width := S(150);
  FBtnOpen.Visible := False;
  FBtnOpen.OnClick := @OpenClick;

  FBox := TScrollBox.Create(Self);
  FBox.Parent := Self;
  FBox.Align := alClient;
  FBox.BorderStyle := bsNone;
  FBox.Color := Color;
  FBox.HorzScrollBar.Tracking := True;
  FBox.VertScrollBar.Tracking := True;
  FBox.VertScrollBar.Increment := S(40);
  FBox.OnResize := @BoxResize;

  FPaint := TPaintBox.Create(Self);
  FPaint.Parent := FBox;
  FPaint.SetBounds(0, 0, 100, 100);
  FPaint.OnPaint := @PaintPages;
end;

destructor TPdfPreviewView.Destroy;
begin
  FImgs[0].Free;
  FImgs[1].Free;
  FPreview.Free;
  inherited Destroy;
end;

procedure TPdfPreviewView.LoadAssets;
var
  i: Integer;
  cand: string;
begin
  for i := 0 to 1 do
    FreeAndNil(FImgs[i]);
  if FPreview = nil then
    Exit;
  for i := 0 to 1 do
    if (FPreview.ImgFile[i] <> '') and FileExists(FPreview.ImgFile[i]) then
    begin
      FImgs[i] := TPicture.Create;
      try
        FImgs[i].LoadFromFile(FPreview.ImgFile[i]);
      except
        FreeAndNil(FImgs[i]);
      end;
    end;
  for i := 0 to 3 do
  begin
    RegisterPrivateFont(FPreview.FontFile[i]);
    FFonts[i] := FPreview.FontFamily[i];
    {$IFNDEF WINDOWS}
    // GTK/Pango hiểu số cuối tên (VD "Exo 2") là cỡ chữ → thêm dấu phẩy để giữ nguyên tên họ
    if (FFonts[i] <> '') and (FFonts[i][Length(FFonts[i])] in ['0'..'9']) then
      FFonts[i] := FFonts[i] + ',';
    {$ENDIF}
    // phông SemiBold đăng ký dưới tên họ riêng (VD "Chakra Petch SemiBold") với GDI
    if Pos('semibold', LowerCase(ExtractFileName(FPreview.FontFile[i]))) > 0 then
    begin
      cand := FFonts[i] + ' SemiBold';
      if Screen.Fonts.IndexOf(cand) >= 0 then
        FFonts[i] := cand;
    end;
  end;
end;

procedure TPdfPreviewView.SetPreview(P: TPdfPreview; const Msg: string);
var
  keep: Integer;
begin
  keep := FBox.VertScrollBar.Position;
  FreeAndNil(FPreview);
  FPreview := P;
  FMessage := Msg;
  LoadAssets;
  Relayout;
  FBox.VertScrollBar.Position := Min(keep, Max(0, FPaint.Height - FBox.ClientHeight));
  FPaint.Invalidate;
  UpdatePageLabel;
end;

procedure TPdfPreviewView.ShowMessageText(const Msg: string);
begin
  SetPreview(nil, Msg);
end;

function TPdfPreviewView.Scale: Double;
var
  avail: Integer;
begin
  if (FPreview = nil) or (FPreview.PW <= 0) then
    Exit(3);
  if FZoom = 0 then
  begin
    avail := FBox.ClientWidth - 2 * GAP;
    if FBox.VertScrollBar.IsScrollBarVisible then
      avail := avail - 0;
    Result := Max(0.5, avail / FPreview.PW);
  end
  else
    Result := Screen.PixelsPerInch / 25.4 * FZoom / 100;
end;

function TPdfPreviewView.PageTop(I: Integer): Integer;
begin
  Result := GAP + I * (Round(FPreview.PH * Scale) + GAP);
end;

procedure TPdfPreviewView.Relayout;
var
  sc: Double;
  w, h: Integer;
begin
  if (FPreview = nil) or (FPreview.PageCount = 0) then
  begin
    FPaint.SetBounds(0, 0, Max(10, FBox.ClientWidth), Max(10, FBox.ClientHeight));
    Exit;
  end;
  sc := Scale;
  w := Round(FPreview.PW * sc) + 2 * GAP;
  h := PageTop(FPreview.PageCount);
  FPaint.SetBounds(0, 0, Max(w, FBox.ClientWidth), h);
end;

procedure TPdfPreviewView.BoxResize(Sender: TObject);
begin
  FCbZoom.Left := FBar.ClientWidth - FCbZoom.Width - S(8);
  FBtnOpen.Left := FCbZoom.Left - FBtnOpen.Width - S(8);
  Relayout;
  FPaint.Invalidate;
end;

procedure TPdfPreviewView.BoxScroll(Sender: TObject);
begin
  UpdatePageLabel;
end;

procedure TPdfPreviewView.UpdatePageLabel;
var
  ph, cur: Integer;
begin
  if (FPreview = nil) or (FPreview.PageCount = 0) then
  begin
    FLblPage.Caption := _('Xem trước');
    Exit;
  end;
  ph := Round(FPreview.PH * Scale) + GAP;
  cur := EnsureRange((FBox.VertScrollBar.Position + FBox.ClientHeight div 3) div Max(1, ph), 0, FPreview.PageCount - 1);
  FLblPage.Caption := Format(_('Xem trước · trang %d/%d'), [cur + 1, FPreview.PageCount]);
end;

procedure TPdfPreviewView.ZoomChange(Sender: TObject);
begin
  case FCbZoom.ItemIndex of
    1: FZoom := 50;
    2: FZoom := 75;
    3: FZoom := 100;
    4: FZoom := 150;
  else
    FZoom := 0;
  end;
  Relayout;
  FPaint.Invalidate;
  UpdatePageLabel;
end;

procedure TPdfPreviewView.OpenClick(Sender: TObject);
begin
  if Assigned(FOnOpen) then
    FOnOpen(Self);
end;

procedure TPdfPreviewView.PaintPages(Sender: TObject);
var
  c: TCanvas;
  sc: Double;
  i, j, x0, y0, pw, ph, baseline: Integer;
  op: TPvOp;
  r: TRect;
  tm: TTextMetric;
  clip: TRect;

  function PX(V: Double): Integer;
  begin
    Result := x0 + Round(V * sc);
  end;

  function PY(V: Double): Integer;
  begin
    Result := y0 + Round(V * sc);
  end;

begin
  c := FPaint.Canvas;
  c.Brush.Color := Color;
  c.FillRect(0, 0, FPaint.Width, FPaint.Height);
  if (FPreview = nil) or (FPreview.PageCount = 0) then
  begin
    c.Font.Color := ClrMuted;
    c.Font.Height := -S(13);
    c.TextOut(S(16), S(16), FMessage);
    Exit;
  end;
  sc := Scale;
  pw := Round(FPreview.PW * sc);
  ph := Round(FPreview.PH * sc);
  x0 := Max(GAP, (FPaint.Width - pw) div 2);
  clip := c.ClipRect;
  for i := 0 to FPreview.PageCount - 1 do
  begin
    y0 := PageTop(i);
    if (y0 > clip.Bottom) or (y0 + ph < clip.Top) then
      Continue;     // chỉ vẽ trang đang thấy
    // bóng + giấy
    c.Pen.Style := psClear;
    c.Brush.Color := $00C8C2BC;
    c.Rectangle(x0 + 3, y0 + 3, x0 + pw + 3, y0 + ph + 3);
    c.Brush.Color := clWhite;
    c.Rectangle(x0, y0, x0 + pw, y0 + ph);
    for j := 0 to High(FPreview.Pages[i]) do
    begin
      op := FPreview.Pages[i][j];
      case op.Kind of
        pvBox:
          begin
            c.Pen.Style := psClear;
            c.Brush.Style := bsSolid;
            c.Brush.Color := RgbToColor(op.Color);
            r := Types.Rect(PX(op.X), PY(op.Y), PX(op.X + op.W) + 1, PY(op.Y + op.H) + 1);
            if op.Radius > 0 then
              c.RoundRect(r, Round(op.Radius * sc * 2), Round(op.Radius * sc * 2))
            else
              c.FillRect(r);
          end;
        pvFrame:
          begin
            c.Brush.Style := bsClear;
            c.Pen.Style := psSolid;
            c.Pen.Color := RgbToColor(op.Color);
            c.Pen.Width := Max(1, Round(op.LineW * sc));
            r := Types.Rect(PX(op.X), PY(op.Y), PX(op.X + op.W), PY(op.Y + op.H));
            if op.Radius > 0 then
              c.RoundRect(r, Round(op.Radius * sc * 2), Round(op.Radius * sc * 2))
            else
              c.Rectangle(r);
            c.Brush.Style := bsSolid;
          end;
        pvLine:
          begin
            c.Pen.Style := psSolid;
            c.Pen.Color := RgbToColor(op.Color);
            c.Pen.Width := Max(1, Round(op.LineW * sc));
            c.Line(PX(op.X), PY(op.Y), PX(op.W), PY(op.H));
          end;
        pvImage:
          if (op.Img in [0, 1]) and (FImgs[op.Img] <> nil) then
            c.StretchDraw(Types.Rect(PX(op.X), PY(op.Y), PX(op.X + op.W), PY(op.Y + op.H)), FImgs[op.Img].Graphic);
        pvText:
          begin
            c.Brush.Style := bsClear;
            c.Font.Name := FFonts[EnsureRange(op.Font, 0, 3)];
            if FPreview.FontBold[EnsureRange(op.Font, 0, 3)] then
              c.Font.Style := [fsBold]
            else
              c.Font.Style := [];
            c.Font.Height := -Max(1, Round(op.Size * PtToMm * sc));
            c.Font.Color := RgbToColor(op.Color);
            tm := Default(TTextMetric);
            GetTextMetrics(c.Handle, tm);
            baseline := PY(op.Y + op.Size * PtToMm * 0.82);
            c.TextOut(PX(op.X), baseline - tm.tmAscent, op.S);
            c.Brush.Style := bsSolid;
          end;
      end;
    end;
  end;
  c.Pen.Width := 1;
  c.Pen.Style := psSolid;
  UpdatePageLabel;   // cuộn khung → vẽ lại → cập nhật số trang
end;

finalization
  Registered.Free;

end.
