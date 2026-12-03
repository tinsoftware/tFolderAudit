{ tFolderAudit – hộp thoại "Trình bày" của hồ sơ báo cáo: phông chữ, cỡ chữ, khổ giấy, hướng, lề, giãn dòng,
  màu chủ đạo, bảng kẻ sọc, số trang – bên phải xem trước trực tiếp trang báo cáo (dữ liệu thật nếu đã quét,
  không thì dữ liệu mẫu). }
unit tfa_styleform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, Spin,
  tfa_model, tfa_profiles, tfa_style, tfa_report;

type
  PScanInfo = ^TScanInfo;

{ sửa Prof.Style và Prof.Landscape; Root = cây đã quét (nil → dữ liệu mẫu) }
function EditReportStyle(AOwner: TComponent; Prof: TReportProfile; Root: TDirNode): Boolean;
{ cây thư mục mẫu để xem trước khi chưa quét (người gọi giải phóng) }
function SampleTree: TDirNode;
{ dựng bản xem trước PDF cho hồ sơ (không đọc quyền, không so sánh) – lỗi trả nil + Err }
function MakeReportPreview(Prof: TReportProfile; Root: TDirNode; Info: PScanInfo; out Err: string): TObject;

implementation

uses
  Math, tfa_ui, tfa_pdf, tfa_pdfview, tfa_combo, tfa_i18n;

type
  { TStyleForm }
  TStyleForm = class(TForm)
  private
    FProf: TReportProfile;     // bản sao để xem trước
    FRoot: TDirNode;
    FOwnRoot: Boolean;
    FLoading: Boolean;
    CbHead, CbBody, CbPaper, CbOrient: TComboBox;
    SpBody, SpHead, SpTable: TFloatSpinEdit;
    SpLine, SpMT, SpMB, SpML, SpMR: TSpinEdit;
    BtnColor: TColorButton;
    ChkZebra, ChkPageNum: TCheckBox;
    View: TPdfPreviewView;
    Timer: TTimer;
    function Lbl(const Cap: string; X, Y: Integer; Bold: Boolean = False): TLabel;
    function Combo(X, Y, W: Integer): TComboBox;
    function FSpin(X, Y: Integer; AMin, AMax, AStep: Double): TFloatSpinEdit;
    function ISpin(X, Y, AMin, AMax, AStep: Integer): TSpinEdit;
    procedure FillFonts(Cb: TComboBox; Head: Boolean);
    procedure LoadStyle(const St: TReportStyle; Land: Boolean);
    procedure Changed(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure DefaultsClick(Sender: TObject);
    procedure OkClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
  public
    constructor CreateDlg(AOwner: TComponent; Prof: TReportProfile; Root: TDirNode);
    destructor Destroy; override;
    function GetStyle(out Land: Boolean): TReportStyle;
  end;

function SampleTree: TDirNode;
var
  d, e: TDirNode;
  t: TDateTime;

  procedure F(N: TDirNode; const Name: string; MB: Double; AgeDays: Integer);
  begin
    N.AddFile(Name, Round(MB * 1024 * 1024), Round(MB * 1024 * 1024), t - AgeDays, 0);
  end;

begin
  t := Now;
  {$IFDEF WINDOWS}
  Result := TDirNode.Create('D:\Share', nil);
  {$ELSE}
  Result := TDirNode.Create('/srv/share', nil);
  {$ENDIF}
  Result.MTime := t;
  d := Result.AddDir(_('Kế toán'));
  F(d, 'So cai 2026.xlsx', 42, 12);
  F(d, 'Bao cao thue Q3.pdf', 18, 70);
  e := d.AddDir('2025');
  F(e, 'Chung tu 2025.zip', 640, 300);
  F(e, 'Hoa don dien tu.zip', 210, 420);
  d := Result.AddDir(_('Kinh doanh'));
  F(d, 'Hop dong khach hang.pdf', 95, 30);
  F(d, 'Bang gia 2026.xlsx', 3, 5);
  F(d, 'Video gioi thieu.mp4', 1250, 800);
  d := Result.AddDir(_('Nhân sự'));
  F(d, 'Ho so nhan vien.docx', 25, 200);
  F(d, 'Bang luong.xlsx', 6, 15);
  d := Result.AddDir(_('Dự án'));
  e := d.AddDir('2026');
  F(e, 'Ban ve thiet ke.dwg', 380, 40);
  F(e, 'Anh cong trinh.jpg', 9, 60);
  e := d.AddDir('2024');
  F(e, 'Luu tru du an.7z', 2900, 1100);
  Result.Aggregate;
end;

function MakeReportPreview(Prof: TReportProfile; Root: TDirNode; Info: PScanInfo; out Err: string): TObject;
var
  p: TReportProfile;
  rep: TReport;
  inf: TScanInfo;
begin
  Result := nil;
  Err := '';
  p := TReportProfile.Create;
  try
    p.Assign(Prof);
    p.SecPerm := False;      // đọc quyền chậm – chỉ lập khi xuất
    p.SecCompare := False;
    inf := Default(TScanInfo);
    if Info <> nil then
      inf := Info^
    else
    begin
      inf.Path := Root.FullPath;
      inf.ScanEnd := Now;
      inf.Elevated := True;
    end;
    rep := nil;
    try
      try
        rep := BuildReport(Root, p, inf);
        if Prof.SecPerm then
        begin
          rep.P.SecPerm := True;     // giữ chỗ cho mục kết hợp – ghi chú "lập khi xuất"
          rep.Combo := Default(TComboData);
          rep.Combo.Skipped := True;
        end;
        Result := BuildPdfPreview(rep);
      except
        on E: Exception do
          Err := E.Message;
      end;
    finally
      rep.Free;
    end;
  finally
    p.Free;
  end;
end;

{ TStyleForm }

function TStyleForm.Lbl(const Cap: string; X, Y: Integer; Bold: Boolean): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := Self;
  Result.Caption := Cap;
  Result.ShowAccelChar := False;
  Result.SetBounds(X, Y, 10, 10);
  Result.AutoSize := True;
  if Bold then
  begin
    Result.Font.Name := UIFontHead;
    Result.Font.Style := [fsBold];
    Result.Font.Color := ClrInk;
  end
  else
    Result.Font.Color := ClrText;
end;

function TStyleForm.Combo(X, Y, W: Integer): TComboBox;
begin
  Result := TComboBox.Create(Self);
  Result.Parent := Self;
  Result.Style := csDropDownList;
  Result.SetBounds(X, Y, W, S(26));
  Result.OnChange := @Changed;
end;

function TStyleForm.FSpin(X, Y: Integer; AMin, AMax, AStep: Double): TFloatSpinEdit;
begin
  Result := TFloatSpinEdit.Create(Self);
  Result.Parent := Self;
  Result.DecimalPlaces := 1;
  Result.MinValue := AMin;
  Result.MaxValue := AMax;
  Result.Increment := AStep;
  Result.SetBounds(X, Y, S(76), S(26));
  Result.OnChange := @Changed;
end;

function TStyleForm.ISpin(X, Y, AMin, AMax, AStep: Integer): TSpinEdit;
begin
  Result := TSpinEdit.Create(Self);
  Result.Parent := Self;
  Result.MinValue := AMin;
  Result.MaxValue := AMax;
  Result.Increment := AStep;
  Result.SetBounds(X, Y, S(66), S(26));
  Result.OnChange := @Changed;
end;

procedure TStyleForm.FillFonts(Cb: TComboBox; Head: Boolean);
var
  i: Integer;
  b: Boolean;
  s: string;
begin
  Cb.Items.Clear;
  if Head then
    Cb.Items.Add(_('Mặc định (Chakra Petch)'))
  else
    Cb.Items.Add(_('Mặc định (Exo 2)'));
  for i := 0 to High(STYLE_FONTS) do
  begin
    s := STYLE_FONTS[i].Family;
    if not STYLE_FONTS[i].Bundled and (StyleFontFile(s, False, False, b) = '') then
      s := s + _(' – không có trên máy này');
    Cb.Items.Add(s);
  end;
end;

constructor TStyleForm.CreateDlg(AOwner: TComponent; Prof: TReportProfile; Root: TDirNode);
var
  x0, x1, y, wl: Integer;
  b: TTfaButton;
begin
  inherited CreateNew(AOwner, 1);
  FLoading := True;
  FProf := TReportProfile.Create;
  FProf.Assign(Prof);
  FRoot := Root;
  if FRoot = nil then
  begin
    FRoot := SampleTree;
    FOwnRoot := True;
  end;
  Caption := _('Trình bày báo cáo – ') + Prof.Name;
  Position := poOwnerFormCenter;
  BorderStyle := bsSizeable;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  Width := Min(S(1160), Screen.WorkAreaWidth - S(40));
  Height := Min(S(720), Screen.WorkAreaHeight - S(40));
  Constraints.MinWidth := S(820);
  Constraints.MinHeight := S(560);
  wl := S(380);
  x0 := S(18);
  x1 := x0 + S(150);

  y := S(16);
  Lbl(_('Phông chữ'), x0, y, True);
  Inc(y, S(26));
  Lbl(_('Tiêu đề'), x0, y + S(4));
  CbHead := Combo(x1, y, wl - x1 + x0 - S(10));
  FillFonts(CbHead, True);
  Inc(y, S(32));
  Lbl(_('Nội dung'), x0, y + S(4));
  CbBody := Combo(x1, y, wl - x1 + x0 - S(10));
  FillFonts(CbBody, False);
  Inc(y, S(30));
  with Lbl(_('PDF nhúng phông vào file – người nhận không cần cài phông.'), x0, y) do
    Font.Color := ClrMuted;

  Inc(y, S(30));
  Lbl(_('Cỡ chữ (pt)'), x0, y, True);
  Inc(y, S(26));
  Lbl(_('Nội dung'), x0, y + S(4));
  SpBody := FSpin(x1, y, 7, 14, 0.5);
  Inc(y, S(32));
  Lbl(_('Tiêu đề mục'), x0, y + S(4));
  SpHead := FSpin(x1, y, 9, 20, 0.5);
  Inc(y, S(32));
  Lbl(_('Bảng'), x0, y + S(4));
  SpTable := FSpin(x1, y, 6, 12, 0.5);
  Inc(y, S(32));
  Lbl(_('Giãn dòng (%)'), x0, y + S(4));
  SpLine := ISpin(x1, y, 80, 200, 10);

  Inc(y, S(40));
  Lbl(_('Trang'), x0, y, True);
  Inc(y, S(26));
  Lbl(_('Khổ giấy'), x0, y + S(4));
  CbPaper := Combo(x1, y, S(90));
  CbPaper.Items.AddStrings(['A4', 'A3', 'A5', 'Letter']);
  CbOrient := Combo(x1 + S(98), y, S(110));
  CbOrient.Items.Add(_('Dọc'));
  CbOrient.Items.Add(_('Ngang'));
  Inc(y, S(32));
  Lbl(_('Lề trên / dưới (mm)'), x0, y + S(4));
  SpMT := ISpin(x1, y, 3, 60, 1);
  SpMB := ISpin(x1 + S(74), y, 3, 60, 1);
  Inc(y, S(32));
  Lbl(_('Lề trái / phải (mm)'), x0, y + S(4));
  SpML := ISpin(x1, y, 3, 60, 1);
  SpMR := ISpin(x1 + S(74), y, 3, 60, 1);

  Inc(y, S(40));
  Lbl(_('Màu & bảng'), x0, y, True);
  Inc(y, S(26));
  Lbl(_('Màu chủ đạo'), x0, y + S(4));
  BtnColor := TColorButton.Create(Self);
  BtnColor.Parent := Self;
  BtnColor.SetBounds(x1, y, S(90), S(26));
  BtnColor.OnColorChanged := @Changed;
  Inc(y, S(32));
  ChkZebra := TCheckBox.Create(Self);
  ChkZebra.Parent := Self;
  ChkZebra.Caption := _('Bảng kẻ sọc (dòng chẵn tô nền)');
  ChkZebra.SetBounds(x0, y, wl, S(22));
  ChkZebra.OnChange := @Changed;
  Inc(y, S(26));
  ChkPageNum := TCheckBox.Create(Self);
  ChkPageNum.Parent := Self;
  ChkPageNum.Caption := _('Số trang "Trang x/y" ở chân trang (PDF)');
  ChkPageNum.SetBounds(x0, y, wl, S(22));
  ChkPageNum.OnChange := @Changed;

  // nút
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Caption := _('Mặc định');
  b.Anchors := [akLeft, akBottom];
  b.SetBounds(x0, ClientHeight - S(52), S(110), S(36));
  b.OnClick := @DefaultsClick;
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Caption := _('Huỷ');
  b.Anchors := [akRight, akBottom];
  b.SetBounds(ClientWidth - S(126), ClientHeight - S(52), S(110), S(36));
  b.OnClick := @CancelClick;
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Kind := bkPrimary;
  b.Icon := 'save';
  b.Caption := _('Áp dụng');
  b.Anchors := [akRight, akBottom];
  b.SetBounds(ClientWidth - S(266), ClientHeight - S(52), S(130), S(36));
  b.OnClick := @OkClick;

  View := TPdfPreviewView.Create(Self);
  View.Parent := Self;
  View.SetBounds(x0 + wl + S(10), S(10), ClientWidth - (x0 + wl + S(10)) - S(10), ClientHeight - S(72));
  View.Anchors := [akLeft, akTop, akRight, akBottom];

  Timer := TTimer.Create(Self);
  Timer.Enabled := False;
  Timer.Interval := 250;
  Timer.OnTimer := @TimerTick;

  LoadStyle(Prof.Style, Prof.Landscape);
  FLoading := False;
  View.ShowMessageText(_('Đang dựng bản xem trước…'));
  Timer.Enabled := True;
end;

destructor TStyleForm.Destroy;
begin
  FProf.Free;
  if FOwnRoot then
    FRoot.Free;
  inherited Destroy;
end;

procedure TStyleForm.LoadStyle(const St: TReportStyle; Land: Boolean);
var
  c: LongWord;
begin
  FLoading := True;
  CbHead.ItemIndex := StyleFontIndex(St.FontHead) + 1;
  CbBody.ItemIndex := StyleFontIndex(St.FontBody) + 1;
  SpBody.Value := St.BodyPt;
  SpHead.Value := St.HeadPt;
  SpTable.Value := St.TablePt;
  SpLine.Value := St.LineSpacing;
  CbPaper.ItemIndex := EnsureRange(St.Paper, 0, 3);
  CbOrient.ItemIndex := Ord(Land);
  SpMT.Value := St.MarginT;
  SpMB.Value := St.MarginB;
  SpML.Value := St.MarginL;
  SpMR.Value := St.MarginR;
  c := HexToRgb(St.Primary, $2563EB);
  BtnColor.ButtonColor := TColor(((c and $FF) shl 16) or (c and $FF00) or ((c shr 16) and $FF));
  ChkZebra.Checked := St.Zebra;
  ChkPageNum.Checked := St.PageNum;
  FLoading := False;
end;

function TStyleForm.GetStyle(out Land: Boolean): TReportStyle;
var
  c: LongWord;
begin
  Result := FProf.Style;
  if CbHead.ItemIndex > 0 then
    Result.FontHead := STYLE_FONTS[CbHead.ItemIndex - 1].Family
  else
    Result.FontHead := '';
  if CbBody.ItemIndex > 0 then
    Result.FontBody := STYLE_FONTS[CbBody.ItemIndex - 1].Family
  else
    Result.FontBody := '';
  Result.BodyPt := SpBody.Value;
  Result.HeadPt := SpHead.Value;
  Result.TablePt := SpTable.Value;
  Result.LineSpacing := SpLine.Value;
  Result.Paper := Max(0, CbPaper.ItemIndex);
  Land := CbOrient.ItemIndex = 1;
  Result.MarginT := SpMT.Value;
  Result.MarginB := SpMB.Value;
  Result.MarginL := SpML.Value;
  Result.MarginR := SpMR.Value;
  c := ColorToRGB(BtnColor.ButtonColor);
  Result.Primary := Format('#%.2X%.2X%.2X', [c and $FF, (c shr 8) and $FF, (c shr 16) and $FF]);
  Result.Zebra := ChkZebra.Checked;
  Result.PageNum := ChkPageNum.Checked;
end;

procedure TStyleForm.Changed(Sender: TObject);
begin
  if FLoading then
    Exit;
  Timer.Enabled := False;   // gõ liên tục → chỉ dựng lại khi dừng tay
  Timer.Enabled := True;
end;

procedure TStyleForm.TimerTick(Sender: TObject);
var
  land: Boolean;
  pv: TObject;
  err: string;
begin
  Timer.Enabled := False;
  FProf.Style := GetStyle(land);
  FProf.Landscape := land;
  Screen.Cursor := crHourGlass;
  try
    pv := MakeReportPreview(FProf, FRoot, nil, err);
  finally
    Screen.Cursor := crDefault;
  end;
  if pv <> nil then
    View.SetPreview(TPdfPreview(pv))
  else
    View.ShowMessageText(_('Không dựng được bản xem trước: ') + err);
end;

procedure TStyleForm.DefaultsClick(Sender: TObject);
begin
  LoadStyle(DefaultReportStyle, False);
  Changed(nil);
end;

procedure TStyleForm.OkClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure TStyleForm.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function EditReportStyle(AOwner: TComponent; Prof: TReportProfile; Root: TDirNode): Boolean;
var
  f: TStyleForm;
  land: Boolean;
begin
  f := TStyleForm.CreateDlg(AOwner, Prof, Root);
  try
    Result := f.ShowModal = mrOk;
    if Result then
    begin
      Prof.Style := f.GetStyle(land);
      Prof.Landscape := land;
    end;
  finally
    f.Free;
  end;
end;

end.
