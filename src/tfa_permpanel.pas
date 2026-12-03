{ tFolderAudit – thẻ "Phân quyền" trong giao diện: lập ma trận người dùng × thư mục (CHỈ ĐỌC, chạy nền),
  xem dạng lưới tô màu theo level nguồn, xem chi tiết ô, xuất HTML / CSV. }
unit tfa_permpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Spin, Grids, Graphics, Dialogs, Forms, Types,
  tfa_perm, tfa_profiles, tfa_ui;

type
  TGetRootFunc = function: string of object;

  TPermThread = class(TThread)
  private
    FRoot: string;
    FOpt: TPermOptions;
    FMsg: string;
    procedure DoMsg;
    procedure Progress(const Msg: string);
  protected
    procedure Execute; override;
  public
    Matrix: TPermMatrix;
    Error: string;
    History: Boolean;   // so sánh với lần kiểm tra trước + lưu ảnh chụp quyền
    OnMsg: TGetStrProc;
    constructor Create(const ARoot: string; const AOpt: TPermOptions);
  end;

  TPermPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FGetRoot: TGetRootFunc;
    FMatrix: TPermMatrix;
    FThread: TPermThread;
    FOldThread: TPermThread;   // luồng đã xong, giải phóng ở lần chạy sau (không tự giải phóng trong OnTerminate)
    FColors: string;
    Bar1, Bar2, ViewBar, DetailBar: TPanel;
    BtnVMatrix, BtnVRisk, BtnVChg, BtnHead: TTfaButton;
    LvList: TListView;
    FView: Integer;          // 0 ma trận · 1 ngoại lệ & rủi ro · 2 thay đổi
    SpDepth: TSpinEdit;
    EdDepthAt, EdUserMap: TEdit;
    ChkLdap, ChkAdmins, ChkClean: TCheckBox;
    BtnRun, BtnExport, BtnMap, BtnMapClear, BtnColorsReset: TTfaButton;
    Swatches: array[1..6] of TPanel;
    LblRoot, LblStatus, LblDetail: TLabel;
    Grid: TDrawGrid;
    Empty: TLabel;
    procedure BuildUI;
    procedure LayoutBar1(Sender: TObject);
    procedure LayoutBar2(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure ExportClick(Sender: TObject);
    procedure MapClick(Sender: TObject);
    procedure MapClearClick(Sender: TObject);
    procedure SwatchClick(Sender: TObject);
    procedure ColorsResetClick(Sender: TObject);
    procedure ThreadMsg(const S: string);
    procedure ThreadDone(Sender: TObject);
    procedure FillGrid;
    procedure SetView(V: Integer);
    procedure ViewClick(Sender: TObject);
    procedure LayoutViewBar(Sender: TObject);
    procedure HeadClick(Sender: TObject);
    procedure FillList;
    procedure ListDrawItem(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure UpdateSwatches;
    function LevelColor(L: Integer): TColor;
    function Ancestor(F, L: Integer): Integer;
    procedure GridDrawCell(Sender: TObject; aCol, aRow: Integer; aRect: TRect; aState: TGridDrawState);
    procedure GridSelectCell(Sender: TObject; aCol, aRow: Integer; var CanSelect: Boolean);
    procedure GridMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure SaveOptions;
    function CurrentOptions: TPermOptions;
  public
    constructor CreatePanel(AOwner: TComponent; ASettings: TAppSettings; AGetRoot: TGetRootFunc);
    destructor Destroy; override;
    procedure RootChanged;
    procedure Run;
    function Busy: Boolean;
    procedure StopAndWait;
  end;

implementation

uses
  Math, StrUtils, LCLType, tfa_permhtml, tfa_permxlsx, tfa_permrisk, tfa_permsnap, tfa_acl, tfa_sys, tfa_fmt, tfa_scan, tfa_rephead, tfa_headform, tfa_i18n;

const
  FIXEDCOLS = 3;

function ColorToHex(C: TColor): string;
var
  rgb: LongInt;
begin
  rgb := ColorToRGB(C);
  Result := '#' + IntToHex(Red(rgb), 2) + IntToHex(Green(rgb), 2) + IntToHex(Blue(rgb), 2);
end;

{ ---------- luồng nền ---------- }

constructor TPermThread.Create(const ARoot: string; const AOpt: TPermOptions);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FRoot := ARoot;
  FOpt := AOpt;
end;

procedure TPermThread.DoMsg;
begin
  if Assigned(OnMsg) then
    OnMsg(FMsg);
end;

procedure TPermThread.Progress(const Msg: string);
begin
  FMsg := Msg;
  Synchronize(@DoMsg);
end;

procedure TPermThread.Execute;
begin
  try
    Matrix := BuildPermMatrix(FRoot, FOpt, @Progress);
    if History then
    begin
      AttachPermCompare(Matrix, FindPrevPermSnapshot(Matrix));
      SavePermSnapshot(Matrix);
    end;
  except
    on E: Exception do
      Error := E.Message;
  end;
end;

{ ---------- thẻ ---------- }

constructor TPermPanel.CreatePanel(AOwner: TComponent; ASettings: TAppSettings; AGetRoot: TGetRootFunc);
begin
  inherited Create(AOwner);
  FSettings := ASettings;
  FGetRoot := AGetRoot;
  FColors := FSettings.PermColors;
  BevelOuter := bvNone;
  Color := clWhite;
  BuildUI;
end;

destructor TPermPanel.Destroy;
begin
  StopAndWait;
  FreeAndNil(FMatrix);
  inherited Destroy;
end;

function TPermPanel.Busy: Boolean;
begin
  Result := FThread <> nil;
end;

procedure TPermPanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    // không dừng giữa chừng được (gọi hệ thống) – chờ luồng xong, bỏ kết quả
    FThread.OnTerminate := nil;
    FThread.OnMsg := nil;
    FThread.WaitFor;
    FreeAndNil(FThread.Matrix);
    FreeAndNil(FThread);
  end;
  if FOldThread <> nil then
  begin
    FOldThread.WaitFor;
    FreeAndNil(FOldThread);
  end;
end;

function MkLabel(AParent: TWinControl; const Cap: string; Bold: Boolean = False): TLabel;
begin
  Result := TLabel.Create(AParent);
  Result.Parent := AParent;
  Result.ShowAccelChar := False;
  Result.Caption := Cap;
  if Bold then
  begin
    Result.Font.Name := UIFontHead;
    Result.Font.Style := [fsBold];
    Result.Font.Color := ClrInk;
  end
  else
    Result.Font.Color := ClrText;
end;

procedure TPermPanel.BuildUI;
var
  i: Integer;
  lbl: TLabel;
begin
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(44);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar1;

  lbl := MkLabel(Bar1, _('Độ sâu'), True);
  lbl.Tag := 1;
  SpDepth := TSpinEdit.Create(Self);
  SpDepth.Parent := Bar1;
  SpDepth.MinValue := 1;
  SpDepth.MaxValue := 9;
  SpDepth.Value := EnsureRange(FSettings.PermDepth, 1, 9);
  SpDepth.Hint := _('Số level hiển thị – thư mục gốc là level 1');
  SpDepth.ShowHint := True;
  lbl := MkLabel(Bar1, _('Nhánh riêng'), True);
  lbl.Tag := 2;
  EdDepthAt := TEdit.Create(Self);
  EdDepthAt.Parent := Bar1;
  EdDepthAt.Text := FSettings.PermDepthAt;
  EdDepthAt.TextHint := _('VD: Kế toán=4; Dự án\2026=5');
  EdDepthAt.Hint := _('Độ sâu riêng cho từng nhánh (thư mục tương đối so với gốc), ngăn cách bằng ";"');
  EdDepthAt.ShowHint := True;
  lbl := MkLabel(Bar1, _('Họ tên'), True);
  lbl.Tag := 3;
  EdUserMap := TEdit.Create(Self);
  EdUserMap.Parent := Bar1;
  EdUserMap.ReadOnly := True;
  EdUserMap.Text := FSettings.PermUserMap;
  EdUserMap.TextHint := _('tự lấy từ Active Directory');
  EdUserMap.Hint := _('File CSV: tài khoản;họ tên;phòng ban – ưu tiên hơn thông tin trong Active Directory');
  EdUserMap.ShowHint := True;
  BtnMap := TTfaButton.Create(Self);
  BtnMap.Parent := Bar1;
  BtnMap.Kind := bkLight;
  BtnMap.Icon := 'user-search';
  BtnMap.Caption := 'CSV…';
  BtnMap.Hint := _('Chọn file ánh xạ tài khoản → họ tên, phòng ban');
  BtnMap.ShowHint := True;
  BtnMap.OnClick := @MapClick;
  BtnMapClear := TTfaButton.Create(Self);
  BtnMapClear.Parent := Bar1;
  BtnMapClear.Kind := bkLight;
  BtnMapClear.Icon := 'x';
  BtnMapClear.IconOnly := True;
  BtnMapClear.Hint := _('Bỏ file ánh xạ');
  BtnMapClear.ShowHint := True;
  BtnMapClear.OnClick := @MapClearClick;
  BtnRun := TTfaButton.Create(Self);
  BtnRun.Parent := Bar1;
  BtnRun.Kind := bkPrimary;
  BtnRun.Upper := True;
  BtnRun.Icon := 'shield-check';
  BtnRun.Caption := _('Lập ma trận');
  BtnRun.Hint := _('Đọc danh sách quyền (chỉ đọc – không thay đổi quyền)');
  BtnRun.ShowHint := True;
  BtnRun.OnClick := @RunClick;
  BtnExport := TTfaButton.Create(Self);
  BtnExport.Parent := Bar1;
  BtnExport.Kind := bkLight;
  BtnExport.Icon := 'file-down';
  BtnExport.Caption := _('Xuất…');
  BtnExport.Hint := _('Xuất HTML (bảng ma trận) hoặc CSV');
  BtnExport.ShowHint := True;
  BtnExport.Enabled := False;
  BtnExport.OnClick := @ExportClick;

  Bar2 := TPanel.Create(Self);
  Bar2.Parent := Self;
  Bar2.Align := alTop;
  Bar2.Top := Bar1.Height;
  Bar2.Height := S(34);
  Bar2.BevelOuter := bvNone;
  Bar2.Color := clWhite;
  Bar2.OnResize := @LayoutBar2;
  ChkLdap := TCheckBox.Create(Self);
  ChkLdap.Parent := Bar2;
  ChkLdap.Caption := _('Tra Active Directory');
  ChkLdap.Checked := FSettings.PermLdap;
  ChkLdap.Hint := _('Lấy họ tên, phòng ban, thành viên nhóm lồng nhau từ Active Directory.') + LineEnding +
    _('Chỉ đọc, dùng chính tài khoản Windows đang chạy, có ký số & mã hoá, giới hạn thời gian và số kết quả.');
  ChkLdap.ShowHint := True;
  ChkAdmins := TCheckBox.Create(Self);
  ChkAdmins.Parent := Bar2;
  ChkAdmins.Caption := _('Hiện tài khoản quản trị / hệ thống');
  ChkAdmins.Checked := FSettings.PermAdmins;
  ChkAdmins.Hint := 'SYSTEM, Administrators, CREATOR OWNER, Domain Admins…';
  ChkAdmins.ShowHint := True;
  lbl := MkLabel(Bar2, _('Màu level'), True);
  lbl.Tag := 4;
  for i := 1 to High(Swatches) do
  begin
    Swatches[i] := TPanel.Create(Self);
    Swatches[i].Parent := Bar2;
    Swatches[i].BevelOuter := bvNone;
    Swatches[i].BorderStyle := bsSingle;
    Swatches[i].Caption := IntToStr(i);
    Swatches[i].Font.Name := UIFontHead;
    Swatches[i].Font.Style := [fsBold];
    Swatches[i].Font.Color := ClrInk;
    Swatches[i].ParentBackground := False;
    Swatches[i].Tag := i;
    Swatches[i].Cursor := crHandPoint;
    Swatches[i].Hint := _('Bấm để đổi màu level ') + IntToStr(i);
    Swatches[i].ShowHint := True;
    Swatches[i].OnClick := @SwatchClick;
  end;
  BtnColorsReset := TTfaButton.Create(Self);
  BtnColorsReset.Parent := Bar2;
  BtnColorsReset.Kind := bkLight;
  BtnColorsReset.Icon := 'palette';
  BtnColorsReset.Caption := _('Mặc định');
  BtnColorsReset.OnClick := @ColorsResetClick;
  UpdateSwatches;

  LblRoot := MkLabel(Bar2, '');
  LblRoot.Font.Color := ClrMuted;
  LblRoot.AutoSize := False;

  ViewBar := TPanel.Create(Self);
  ViewBar.Parent := Self;
  ViewBar.Align := alTop;
  ViewBar.Top := Bar1.Height + Bar2.Height;
  ViewBar.Height := S(40);
  ViewBar.BevelOuter := bvNone;
  ViewBar.Color := ClrSoft;
  ViewBar.OnResize := @LayoutViewBar;
  BtnVMatrix := TTfaButton.Create(Self);
  BtnVMatrix.Parent := ViewBar;
  BtnVMatrix.Icon := 'table-2';
  BtnVMatrix.Caption := _('Ma trận');
  BtnVMatrix.Tag := 0;
  BtnVMatrix.OnClick := @ViewClick;
  BtnVRisk := TTfaButton.Create(Self);
  BtnVRisk.Parent := ViewBar;
  BtnVRisk.Icon := 'triangle-alert';
  BtnVRisk.Caption := _('Ngoại lệ & rủi ro');
  BtnVRisk.Tag := 1;
  BtnVRisk.Hint := _('Nhóm chung có quyền ghi, cấp trực tiếp cho người dùng, Toàn quyền, SID mồ côi, tài khoản đã khoá, Deny, tắt kế thừa…');
  BtnVRisk.ShowHint := True;
  BtnVRisk.OnClick := @ViewClick;
  BtnVChg := TTfaButton.Create(Self);
  BtnVChg.Parent := ViewBar;
  BtnVChg.Icon := 'git-compare';
  BtnVChg.Caption := _('@tab|Thay đổi');
  BtnVChg.Tag := 2;
  BtnVChg.Hint := _('So với lần kiểm tra trước của thư mục này (ảnh chụp quyền lưu trên máy)');
  BtnVChg.ShowHint := True;
  BtnVChg.OnClick := @ViewClick;
  ChkClean := TCheckBox.Create(Self);
  ChkClean.Parent := ViewBar;
  ChkClean.Caption := _('Báo cáo sạch');
  ChkClean.Checked := FSettings.PermHead.Clean;
  ChkClean.Hint := _('File xuất không ghi tên, logo, chân trang tFolderAudit');
  ChkClean.ShowHint := True;
  BtnHead := TTfaButton.Create(Self);
  BtnHead.Parent := ViewBar;
  BtnHead.Icon := 'pencil';
  BtnHead.Caption := _('Thông tin báo cáo…');
  BtnHead.Hint := _('Tiêu đề, phụ đề, số hiệu, ngày báo cáo, kính gửi, mức độ mật, đơn vị, người lập, chân trang');
  BtnHead.ShowHint := True;
  BtnHead.OnClick := @HeadClick;

  LvList := TListView.Create(Self);
  LvList.Parent := Self;
  LvList.Align := alClient;
  LvList.ViewStyle := vsReport;
  LvList.ReadOnly := True;
  LvList.RowSelect := True;
  LvList.BorderStyle := bsNone;
  LvList.Visible := False;
  LvList.OnCustomDrawItem := @ListDrawItem;
  SetView(0);

  DetailBar := TPanel.Create(Self);
  DetailBar.Parent := Self;
  DetailBar.Align := alBottom;
  DetailBar.Height := S(52);
  DetailBar.BevelOuter := bvNone;
  DetailBar.Color := ClrSoft;
  LblStatus := MkLabel(DetailBar, _('Chọn thư mục ở thanh trên rồi bấm LẬP MA TRẬN. Công cụ chỉ đọc – không thay đổi quyền.'));
  LblStatus.Font.Color := ClrMuted;
  LblStatus.SetBounds(S(10), S(6), S(1200), S(18));
  LblDetail := MkLabel(DetailBar, '');
  LblDetail.Font.Color := ClrInk;
  LblDetail.SetBounds(S(10), S(27), S(1200), S(18));

  Grid := TDrawGrid.Create(Self);
  Grid.Parent := Self;
  Grid.Align := alClient;
  Grid.BorderStyle := bsNone;
  Grid.DefaultDrawing := False;
  Grid.DefaultRowHeight := S(24);
  Grid.DefaultColWidth := S(86);
  Grid.Options := [goColSizing, goThumbTracking, goDrawFocusSelected];   // đường kẻ tự vẽ (dải level liền mạch)
  Grid.GridLineWidth := 0;
  Grid.FixedCols := 0;
  Grid.FixedRows := 0;
  Grid.ColCount := 1;
  Grid.RowCount := 1;
  Grid.GridLineColor := HexToColor('#CBD5E1');
  Grid.Font.Name := UIFontBody;
  Grid.OnDrawCell := @GridDrawCell;
  Grid.OnSelectCell := @GridSelectCell;
  Grid.OnMouseMove := @GridMouseMove;
  Grid.ShowHint := True;
  Grid.Visible := False;

  Empty := MkLabel(Self, '');
  Empty.Parent := Self;
  Empty.WordWrap := True;
  Empty.AutoSize := False;
  Empty.Align := alClient;
  Empty.BorderSpacing.Around := S(24);
  Empty.Caption :=
    _('Ma trận phân quyền: hàng = người dùng, cột = thư mục (thư mục gốc là level 1).') + LineEnding + LineEnding +
    _('• Mã quyền: R chỉ đọc · RW đọc & ghi · * khác quyền chuẩn (xem chi tiết) · ✕ bị từ chối.') + LineEnding +
    _('• Màu ô = level của thư mục nơi quyền được đặt; chữ đậm gạch chân = đặt trực tiếp tại thư mục đó.') + LineEnding +
    _('• Quyền qua nhóm được tự mở thành từng người, ô ghi số chú thích nhóm.') + LineEnding +
    _('• Độ sâu riêng từng nhánh: VD "Kế toán=4" để xem sâu hơn riêng thư mục Kế toán.') + LineEnding + LineEnding +
    _('An toàn: chỉ ĐỌC danh sách quyền và thông tin tài khoản; không gọi bất kỳ lệnh sửa quyền hay sửa Active Directory nào.');
end;

procedure TPermPanel.LayoutBar1(Sender: TObject);
var
  x, i: Integer;
  c: TControl;

  procedure Put(Ctl: TControl; W: Integer);
  begin
    Ctl.SetBounds(x, (Bar1.Height - Ctl.Height) div 2, W, Ctl.Height);
    Inc(x, W + S(8));
  end;

  function LabelTag(T: Integer): TLabel;
  var
    k: Integer;
  begin
    Result := nil;
    for k := 0 to Bar1.ControlCount - 1 do
      if (Bar1.Controls[k] is TLabel) and (Bar1.Controls[k].Tag = T) then
        Exit(TLabel(Bar1.Controls[k]));
  end;

begin
  x := S(10);
  BtnRun.Height := S(32);
  BtnExport.Height := S(32);
  BtnMap.Height := S(30);
  BtnMapClear.Height := S(30);
  Put(LabelTag(1), S(52));
  Put(SpDepth, S(56));
  Put(LabelTag(2), S(84));
  Put(EdDepthAt, S(190));
  Put(LabelTag(3), S(52));
  Put(EdUserMap, S(170));
  BtnMap.FitWidth;
  Put(BtnMap, BtnMap.Width);
  Put(BtnMapClear, S(30));
  BtnExport.FitWidth;
  BtnRun.FitWidth;
  x := Max(x + S(8), Bar1.ClientWidth - BtnExport.Width - BtnRun.Width - S(26));
  Put(BtnRun, BtnRun.Width);
  Put(BtnExport, BtnExport.Width);
  for i := 0 to Bar1.ControlCount - 1 do
  begin
    c := Bar1.Controls[i];
    if c is TLabel then
      c.Top := (Bar1.Height - c.Height) div 2;
  end;
end;

procedure TPermPanel.LayoutBar2(Sender: TObject);
var
  x, i, k: Integer;
begin
  x := S(10);
  ChkLdap.SetBounds(x, S(7), S(160), S(20));
  Inc(x, S(168));
  ChkAdmins.SetBounds(x, S(7), S(250), S(20));
  Inc(x, S(258));
  for k := 0 to Bar2.ControlCount - 1 do
    if (Bar2.Controls[k] is TLabel) and (Bar2.Controls[k].Tag = 4) then
    begin
      Bar2.Controls[k].SetBounds(x, S(8), S(74), S(18));
      Inc(x, S(78));
    end;
  for i := 1 to High(Swatches) do
  begin
    Swatches[i].SetBounds(x, S(6), S(26), S(22));
    Inc(x, S(30));
  end;
  BtnColorsReset.Height := S(26);
  BtnColorsReset.FitWidth;
  BtnColorsReset.SetBounds(x + S(4), S(4), BtnColorsReset.Width, S(26));
  Inc(x, BtnColorsReset.Width + S(16));
  LblRoot.SetBounds(x, S(8), Max(S(50), Bar2.ClientWidth - x - S(10)), S(18));
end;

procedure TPermPanel.LayoutViewBar(Sender: TObject);
var
  x, i: Integer;
  b: TTfaButton;
begin
  x := S(10);
  for i := 0 to 2 do
  begin
    case i of
      0: b := BtnVMatrix;
      1: b := BtnVRisk;
    else
      b := BtnVChg;
    end;
    b.Height := S(30);
    b.FitWidth;
    b.SetBounds(x, S(5), b.Width, S(30));
    Inc(x, b.Width + S(6));
  end;
  BtnHead.Height := S(30);
  BtnHead.FitWidth;
  x := Max(x + S(10), ViewBar.ClientWidth - S(150) - BtnHead.Width - S(10));
  BtnHead.SetBounds(x, S(5), BtnHead.Width, S(30));
  ChkClean.SetBounds(x + BtnHead.Width + S(12), S(10), S(140), S(20));
end;

procedure TPermPanel.ViewClick(Sender: TObject);
begin
  SetView(TTfaButton(Sender).Tag);
end;

procedure TPermPanel.SetView(V: Integer);
begin
  FView := V;
  BtnVMatrix.Kind := TBtnKind(IfThen(V = 0, Ord(bkPrimary), Ord(bkLight)));
  BtnVRisk.Kind := TBtnKind(IfThen(V = 1, Ord(bkPrimary), Ord(bkLight)));
  BtnVChg.Kind := TBtnKind(IfThen(V = 2, Ord(bkPrimary), Ord(bkLight)));
  BtnVMatrix.Invalidate;
  BtnVRisk.Invalidate;
  BtnVChg.Invalidate;
  if FMatrix = nil then
    Exit;
  Grid.Visible := V = 0;
  LvList.Visible := V > 0;
  if V > 0 then
    FillList;
end;

procedure TPermPanel.ListDrawItem(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState;
  var DefaultDraw: Boolean);
var
  lv: TPermRiskLevel;
begin
  DefaultDraw := True;
  if (FView <> 1) or (FMatrix = nil) or (Item.Index > High(FMatrix.Risks)) then
    Exit;
  lv := FMatrix.Risks[Item.Index].Level;
  Sender.Canvas.Font.Color := HexToColor(RiskLevelColor(lv));
  if lv = rlHigh then
    Sender.Canvas.Font.Style := [fsBold];
end;

procedure TPermPanel.FillList;

  procedure Cols(const Names: array of string; const Widths: array of Integer);
  var
    i: Integer;
  begin
    LvList.Columns.Clear;
    for i := 0 to High(Names) do
      with LvList.Columns.Add do
      begin
        Caption := Names[i];
        Width := S(Widths[i]);
      end;
  end;

var
  i: Integer;
  it: TListItem;
begin
  LvList.Items.BeginUpdate;
  try
    LvList.Items.Clear;
    if FView = 1 then
    begin
      Cols([_('Mức'), _('Vấn đề'), _('Thư mục'), _('Tài khoản'), _('Chi tiết'), _('Khuyến nghị')], [90, 250, 220, 200, 200, 600]);
      for i := 0 to High(FMatrix.Risks) do
      begin
        it := LvList.Items.Add;
        it.Caption := RiskLevelName(FMatrix.Risks[i].Level);
        it.SubItems.Add(FMatrix.Risks[i].Title);
        it.SubItems.Add(FMatrix.Risks[i].Folder);
        it.SubItems.Add(FMatrix.Risks[i].Account);
        it.SubItems.Add(FMatrix.Risks[i].Detail);
        it.SubItems.Add(FMatrix.Risks[i].Advice);
      end;
      if Length(FMatrix.Risks) = 0 then
        LvList.Items.Add.Caption := _('Không phát hiện ngoại lệ trong các thư mục đã kiểm tra.');
    end
    else
    begin
      Cols([_('Thay đổi'), _('Tài khoản'), _('Họ tên'), _('Thư mục'), _('Trước'), _('Nay')], [210, 200, 200, 300, 70, 90]);
      if not FMatrix.CmpHas then
        LvList.Items.Add.Caption := _('Chưa có lần kiểm tra trước của thư mục này – lần sau sẽ so sánh với lần này.')
      else if Length(FMatrix.Changes) = 0 then
        LvList.Items.Add.Caption := _('Không có thay đổi so với ') + FmtDate(FMatrix.CmpTime) + '.';
      for i := 0 to High(FMatrix.Changes) do
      begin
        it := LvList.Items.Add;
        it.Caption := ChangeKindName(FMatrix.Changes[i].Kind);
        it.SubItems.Add(FMatrix.Changes[i].Account);
        it.SubItems.Add(FMatrix.Changes[i].Name);
        it.SubItems.Add(FMatrix.Changes[i].Folder);
        it.SubItems.Add(FMatrix.Changes[i].OldCode);
        it.SubItems.Add(FMatrix.Changes[i].NewCode);
      end;
    end;
  finally
    LvList.Items.EndUpdate;
  end;
end;

procedure TPermPanel.RootChanged;
begin
  if Assigned(FGetRoot) then
    LblRoot.Caption := _('Thư mục: ') + FGetRoot();
end;

function TPermPanel.LevelColor(L: Integer): TColor;
begin
  if FMatrix <> nil then
    Result := HexToColor(FMatrix.LevelColor(L))
  else
    Result := HexToColor(DefaultLevelColors[EnsureRange(L, 0, MAX_LEVEL_COLORS - 1)]);
end;

procedure TPermPanel.UpdateSwatches;
var
  i, k, lv: Integer;
  L: TStringList;
  cols: array[1..6] of string;
begin
  for i := 1 to High(cols) do
    cols[i] := DefaultLevelColors[i];
  L := TStringList.Create;
  try
    L.Delimiter := ';';
    L.StrictDelimiter := True;
    L.DelimitedText := FColors;
    for i := 0 to L.Count - 1 do
    begin
      k := Pos('=', L[i]);
      lv := StrToIntDef(Trim(Copy(L[i], 1, k - 1)), -1);
      if (lv >= 1) and (lv <= High(cols)) then
        cols[lv] := Trim(Copy(L[i], k + 1, MaxInt));
    end;
  finally
    L.Free;
  end;
  for i := 1 to High(Swatches) do
    Swatches[i].Color := HexToColor(cols[i]);
end;

procedure TPermPanel.SwatchClick(Sender: TObject);
var
  dlg: TColorDialog;
  i: Integer;
begin
  dlg := TColorDialog.Create(Self);
  try
    dlg.Color := TPanel(Sender).Color;
    if not dlg.Execute then
      Exit;
    TPanel(Sender).Color := dlg.Color;
    FColors := '';
    for i := 1 to High(Swatches) do
      if not SameText(ColorToHex(Swatches[i].Color), DefaultLevelColors[i]) then
        FColors := FColors + IfThen(FColors <> '', ';') + IntToStr(i) + '=' + ColorToHex(Swatches[i].Color);
    if FMatrix <> nil then
    begin
      i := TPanel(Sender).Tag;
      FMatrix.Colors[i] := ColorToHex(dlg.Color);
      Grid.Invalidate;
    end;
    SaveOptions;
  finally
    dlg.Free;
  end;
end;

procedure TPermPanel.ColorsResetClick(Sender: TObject);
var
  i: Integer;
begin
  FColors := '';
  UpdateSwatches;
  if FMatrix <> nil then
  begin
    for i := 0 to MAX_LEVEL_COLORS - 1 do
      FMatrix.Colors[i] := DefaultLevelColors[i];
    Grid.Invalidate;
  end;
  SaveOptions;
end;

procedure TPermPanel.MapClick(Sender: TObject);
var
  dlg: TOpenDialog;
begin
  dlg := TOpenDialog.Create(Self);
  try
    dlg.Title := _('File ánh xạ tài khoản → họ tên (CSV: tài khoản;họ tên;phòng ban)');
    dlg.Filter := _('CSV (*.csv;*.txt)|*.csv;*.txt|Tất cả|*.*');
    if dlg.Execute then
    begin
      EdUserMap.Text := dlg.FileName;
      SaveOptions;
    end;
  finally
    dlg.Free;
  end;
end;

procedure TPermPanel.MapClearClick(Sender: TObject);
begin
  EdUserMap.Text := '';
  SaveOptions;
end;

procedure TPermPanel.SaveOptions;
begin
  FSettings.PermDepth := SpDepth.Value;
  FSettings.PermDepthAt := Trim(EdDepthAt.Text);
  FSettings.PermUserMap := EdUserMap.Text;
  FSettings.PermColors := FColors;
  FSettings.PermLdap := ChkLdap.Checked;
  FSettings.PermAdmins := ChkAdmins.Checked;
  FSettings.PermHead.Clean := ChkClean.Checked;
end;

procedure TPermPanel.HeadClick(Sender: TObject);
var
  h: TReportHead;
begin
  h := FSettings.PermHead;
  h.Clean := ChkClean.Checked;
  if not EditReportHead(Self, h, IfThen(FMatrix <> nil, FMatrix.Root, '')) then
    Exit;
  FSettings.PermHead := h;
  ChkClean.Checked := h.Clean;
  if FMatrix <> nil then
    FMatrix.Opt.Head := h;
end;

function TPermPanel.CurrentOptions: TPermOptions;
begin
  SaveOptions;
  Result := DefaultPermOptions;
  Result.Depth := SpDepth.Value;
  Result.DepthAt := Trim(EdDepthAt.Text);
  Result.UserMap := EdUserMap.Text;
  Result.Colors := FColors;
  Result.UseLdap := ChkLdap.Checked;
  Result.ShowAdmins := ChkAdmins.Checked;
  Result.Head := FSettings.PermHead;
  Result.Head.Clean := ChkClean.Checked;
end;

procedure TPermPanel.RunClick(Sender: TObject);
begin
  Run;
end;

procedure TPermPanel.Run;
var
  root: string;
begin
  if FThread <> nil then
    Exit;
  if FOldThread <> nil then
  begin
    FOldThread.WaitFor;
    FreeAndNil(FOldThread);
  end;
  root := '';
  if Assigned(FGetRoot) then
    root := Trim(FGetRoot());
  if root = '' then
  begin
    LblStatus.Caption := _('Chưa chọn thư mục.');
    Exit;
  end;
  root := NormalizeScanPath(root);
  if not DirectoryExists(root) then
  begin
    LblStatus.Caption := _('Không có thư mục ') + root;
    Exit;
  end;
  if IsElevated then
    EnableBackupPrivilege;
  LblRoot.Caption := _('Thư mục: ') + root;
  LblStatus.Caption := _('Đang đọc danh sách quyền…');
  LblDetail.Caption := '';
  BtnRun.Enabled := False;
  BtnExport.Enabled := False;
  Screen.Cursor := crAppStart;
  FThread := TPermThread.Create(root, CurrentOptions);
  FThread.OnMsg := @ThreadMsg;
  FThread.History := FSettings.History;
  FThread.OnTerminate := @ThreadDone;
  FThread.Start;
end;

procedure TPermPanel.ThreadMsg(const S: string);
begin
  LblStatus.Caption := Trim(S);
end;

procedure TPermPanel.ThreadDone(Sender: TObject);
var
  t: TPermThread;
begin
  t := FThread;
  FThread := nil;
  Screen.Cursor := crDefault;
  BtnRun.Enabled := True;
  if t = nil then
    Exit;
  if t.Error <> '' then
  begin
    LblStatus.Caption := _('Lỗi: ') + t.Error;
    FreeAndNil(t.Matrix);
  end
  else
  begin
    FreeAndNil(FMatrix);
    FMatrix := t.Matrix;
    t.Matrix := nil;
    FillGrid;
  end;
  FOldThread := t;
end;

procedure TPermPanel.FillGrid;
var
  nStar, r, c, prot: Integer;
begin
  if FMatrix = nil then
    Exit;
  Grid.ColCount := FIXEDCOLS + Length(FMatrix.Folders);
  Grid.RowCount := Max(FMatrix.MaxLevel + 1, FMatrix.MaxLevel + Length(FMatrix.Rows));
  Grid.FixedCols := FIXEDCOLS;
  Grid.FixedRows := FMatrix.MaxLevel;
  Grid.ColWidths[0] := S(150);
  Grid.ColWidths[1] := S(170);
  Grid.ColWidths[2] := S(110);
  Empty.Visible := False;
  Grid.Visible := True;
  BtnExport.Enabled := True;
  nStar := 0;
  for r := 0 to High(FMatrix.Rows) do
    for c := 0 to High(FMatrix.Folders) do
      if (Pos('*', FMatrix.Rows[r].Cells[c].Code) > 0) or (Pos('✕', FMatrix.Rows[r].Cells[c].Code) > 0) then
        Inc(nStar);
  prot := 0;
  for c := 0 to High(FMatrix.Folders) do
    if FMatrix.Folders[c].Protected then
      Inc(prot);
  LblStatus.Caption := Format(_('%d thư mục · %d tài khoản · %d thư mục chặn kế thừa · %d ô khác chuẩn (*) · %d không đọc được quyền · %s%s'),
    [Length(FMatrix.Folders), Length(FMatrix.Rows), prot, nStar, FMatrix.ErrCount, FmtDuration(FMatrix.ElapsedMs),
    IfThen(FMatrix.LdapUsed > 0, ' · ' + IntToStr(FMatrix.LdapUsed) + _(' truy vấn AD (chỉ đọc)'), '')]);
  LblDetail.Caption := _('Bấm vào một ô để xem chi tiết quyền.') +
    IfThen(FMatrix.CmpHas, _('  ·  So với ') + FmtDate(FMatrix.CmpTime) + ': ' + ChangeSummary(FMatrix) +
    _(' (viền vàng = mới cấp / đổi, tên tô vàng = tài khoản mới)'), '');
  BtnVRisk.Caption := _('Ngoại lệ & rủi ro (') + IntToStr(Length(FMatrix.Risks)) + ')';
  BtnVChg.Caption := _('@tab|Thay đổi') + IfThen(FMatrix.CmpHas, ' (' + IntToStr(Length(FMatrix.Changes)) + ')', '');
  LayoutViewBar(nil);
  Grid.Invalidate;
  if GetEnvironmentVariable('TFA_PERMVIEW') <> '' then   // ảnh chụp giao diện tự động
    FView := StrToIntDef(GetEnvironmentVariable('TFA_PERMVIEW'), FView);
  SetView(FView);
end;

function TPermPanel.Ancestor(F, L: Integer): Integer;
begin
  Result := F;
  while (Result >= 0) and (FMatrix.Folders[Result].Level > L) do
    Result := FMatrix.Folders[Result].Parent;
  if (Result >= 0) and (FMatrix.Folders[Result].Level <> L) then
    Result := -1;
end;

procedure TPermPanel.GridDrawCell(Sender: TObject; aCol, aRow: Integer; aRect: TRect; aState: TGridDrawState);
var
  cv: TCanvas;
  f, a, L, r, x, k, tw: Integer;
  cell: TPermCell;
  txt: string;
  bg: TColor;
  row: ^TPermRow;
begin
  cv := Grid.Canvas;
  cv.Font.Name := UIFontBody;
  cv.Font.Size := FS(9);
  cv.Font.Style := [];
  cv.Font.Color := ClrText;
  cv.Brush.Style := bsSolid;
  if FMatrix = nil then
  begin
    cv.Brush.Color := clWhite;
    cv.FillRect(aRect);
    Exit;
  end;
  // ---- vùng tiêu đề trên (dải level) ----
  if aRow < FMatrix.MaxLevel then
  begin
    L := aRow + 1;
    if aCol < FIXEDCOLS then
    begin
      cv.Brush.Color := clWhite;
      cv.FillRect(aRect);
      if aRow = FMatrix.MaxLevel - 1 then
      begin
        cv.Font.Name := UIFontHead;
        cv.Font.Style := [fsBold];
        cv.Font.Color := ClrMuted;
        case aCol of
          0: txt := _('TÀI KHOẢN');
          1: txt := _('HỌ TÊN');
        else
          txt := _('PHÒNG BAN');
        end;
        cv.TextOut(aRect.Left + S(6), aRect.Top + (aRect.Height - cv.TextHeight(txt)) div 2, txt);
      end;
      cv.Pen.Color := HexToColor('#CBD5E1');
      cv.Line(aRect.Left, aRect.Bottom - 1, aRect.Right, aRect.Bottom - 1);
      Exit;
    end;
    f := aCol - FIXEDCOLS;
    a := Ancestor(f, L);
    if a < 0 then
    begin
      cv.Brush.Color := HexToColor('#F8FAFC');
      cv.FillRect(aRect);
      Exit;
    end;
    cv.Brush.Color := LevelColor(L);
    cv.FillRect(aRect);
    // chữ trải qua cả dải: vẽ từ cột đầu dải (thư mục a), cắt theo ô hiện tại
    x := aRect.Left;
    for k := f - 1 downto a do
      Dec(x, Grid.ColWidths[FIXEDCOLS + k]);
    cv.Font.Name := UIFontHead;
    cv.Font.Style := [fsBold];
    cv.Font.Color := ClrInk;
    txt := FMatrix.Folders[a].Name;
    if FMatrix.Folders[a].Protected then
      txt := txt + '  ⛔';
    if FMatrix.Folders[a].Err <> 0 then
      txt := txt + '  !';
    cv.TextRect(aRect, x + S(6), aRect.Top + (aRect.Height - cv.TextHeight(txt)) div 2, txt);
    // đường ngăn: chỉ ở cuối dải
    cv.Pen.Color := HexToColor('#94A3B8');
    if (f = High(FMatrix.Folders)) or (Ancestor(f + 1, L) <> a) then
      cv.Line(aRect.Right - 1, aRect.Top, aRect.Right - 1, aRect.Bottom);
    cv.Line(aRect.Left, aRect.Bottom - 1, aRect.Right, aRect.Bottom - 1);
    Exit;
  end;
  // ---- hàng người dùng ----
  r := aRow - FMatrix.MaxLevel;
  if (r < 0) or (r > High(FMatrix.Rows)) then
  begin
    cv.Brush.Color := clWhite;
    cv.FillRect(aRect);
    Exit;
  end;
  row := @FMatrix.Rows[r];
  if aCol < FIXEDCOLS then
  begin
    if gdSelected in aState then
      bg := HexToColor('#E0E7FF')
    else if row^.Kind = rkImplicit then
      bg := HexToColor('#F1F5F9')
    else if row^.IsNew then
      bg := HexToColor('#FEF9C3')
    else
      bg := clWhite;
    cv.Brush.Color := bg;
    cv.FillRect(aRect);
    case aCol of
      0: txt := IfThen(row^.Info.Account <> '', row^.Info.Account, row^.Sid);
      1: txt := FMatrix.RowName(row^);
    else
      txt := row^.Info.Dept;
    end;
    if row^.Kind = rkImplicit then
      cv.Font.Style := [fsItalic];
    if row^.Kind = rkOrphan then
      cv.Font.Color := ClrDanger;
    if (aCol = 1) and row^.Info.Disabled then
      cv.Font.Color := ClrMuted;
    cv.TextRect(aRect, aRect.Left + S(6), aRect.Top + (aRect.Height - cv.TextHeight('Ag')) div 2, txt);
    cv.Pen.Color := HexToColor('#E2E8F0');
    cv.Line(aRect.Left, aRect.Bottom - 1, aRect.Right, aRect.Bottom - 1);
    cv.Line(aRect.Right - 1, aRect.Top, aRect.Right - 1, aRect.Bottom);
    Exit;
  end;
  f := aCol - FIXEDCOLS;
  cell := row^.Cells[f];
  if (cell.Code <> '') and (cell.Level >= 0) then
    bg := LevelColor(cell.Level)
  else if row^.Kind = rkImplicit then
    bg := HexToColor('#F8FAFC')
  else
    bg := clWhite;
  cv.Brush.Color := bg;
  cv.FillRect(aRect);
  if cell.Code <> '' then
  begin
    cv.Font.Name := UIFontHead;
    if cell.Direct then
    begin
      cv.Font.Style := [fsBold, fsUnderline];
      cv.Font.Color := ClrInk;
    end
    else
      cv.Font.Color := HexToColor('#475569');
    txt := cell.Code;
    tw := cv.TextWidth(txt);
    if cell.Notes <> '' then
    begin
      cv.Font.Size := FS(7);
      k := cv.TextWidth(cell.Notes);
      cv.Font.Size := FS(9);
    end
    else
      k := 0;
    x := aRect.Left + (aRect.Width - tw - k) div 2;
    cv.TextOut(x, aRect.Top + (aRect.Height - cv.TextHeight(txt)) div 2, txt);
    if cell.Notes <> '' then
    begin
      cv.Font.Style := [];
      cv.Font.Size := FS(7);
      cv.Font.Color := ClrText;
      cv.TextOut(x + tw + 1, aRect.Top + S(2), cell.Notes);
    end;
  end;
  cv.Pen.Color := HexToColor('#E2E8F0');
  cv.Line(aRect.Left, aRect.Bottom - 1, aRect.Right, aRect.Bottom - 1);
  cv.Line(aRect.Right - 1, aRect.Top, aRect.Right - 1, aRect.Bottom);
  if cell.Change > 0 then
  begin
    cv.Pen.Color := HexToColor('#EAB308');
    cv.Pen.Width := 2;
    cv.Brush.Style := bsClear;
    cv.Rectangle(aRect.Left + 2, aRect.Top + 2, aRect.Right - 1, aRect.Bottom - 1);
    cv.Pen.Width := 1;
    cv.Brush.Style := bsSolid;
  end;
  if gdFocused in aState then
  begin
    cv.Pen.Color := ClrPrimary;
    cv.Pen.Width := 2;
    cv.Brush.Style := bsClear;
    cv.Rectangle(aRect.Left + 1, aRect.Top + 1, aRect.Right, aRect.Bottom);
    cv.Pen.Width := 1;
  end;
end;

procedure TPermPanel.GridSelectCell(Sender: TObject; aCol, aRow: Integer; var CanSelect: Boolean);
var
  r, f, g: Integer;
  cell: TPermCell;
  s, via: string;
begin
  if FMatrix = nil then
    Exit;
  r := aRow - FMatrix.MaxLevel;
  f := aCol - FIXEDCOLS;
  if (r < 0) or (r > High(FMatrix.Rows)) then
    Exit;
  s := FMatrix.RowName(FMatrix.Rows[r]) + ' (' + FMatrix.Rows[r].Info.Account + ')';
  if (f < 0) or (f > High(FMatrix.Folders)) then
  begin
    if FMatrix.Rows[r].Note <> '' then
      s := s + ' – ' + FMatrix.Rows[r].Note;
    if FMatrix.Rows[r].Groups.Count > 0 then
    begin
      via := '';
      for g := 0 to High(FMatrix.Groups) do
        if FMatrix.Rows[r].Groups.IndexOf(FMatrix.Groups[g].Sid) >= 0 then
          via := via + IfThen(via <> '', ', ') + FMatrix.Groups[g].Info.Account;
      s := s + _(' · thành viên: ') + via;
    end;
    LblDetail.Caption := s;
    Exit;
  end;
  cell := FMatrix.Rows[r].Cells[f];
  s := s + '  →  ' + FMatrix.Folders[f].Path + '  :  ';
  if cell.Code = '' then
    s := s + _('không có quyền')
  else
  begin
    s := s + cell.Code + ' – ' + cell.Detail;
    if cell.Level = 0 then
      s := s + _(' · kế thừa từ phía trên thư mục gốc')
    else if cell.Direct then
      s := s + _(' · đặt trực tiếp tại đây (level ') + IntToStr(cell.Level) + ')'
    else if cell.Level > 0 then
      s := s + _(' · kế thừa từ level ') + IntToStr(cell.Level);
    if cell.Notes <> '' then
    begin
      via := '';
      for g := 0 to High(FMatrix.Groups) do
        if (FMatrix.Groups[g].Note > 0) and
          (Pos(',' + IntToStr(FMatrix.Groups[g].Note) + ',', ',' + cell.Notes + ',') > 0) then
          via := via + IfThen(via <> '', ', ') + FMatrix.Groups[g].Info.Account;
      s := s + _(' · qua nhóm ') + via;
    end;
    if cell.Change = 1 then
      s := s + _(' · MỚI CẤP so với ') + FmtDate(FMatrix.CmpTime)
    else if cell.Change = 2 then
      s := s + _(' · lần trước: ') + cell.OldCode;
  end;
  LblDetail.Caption := s;
end;

procedure TPermPanel.GridMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  c, r, f, a: Integer;
  h: string;
begin
  if FMatrix = nil then
    Exit;
  Grid.MouseToCell(X, Y, c, r);
  h := '';
  f := c - FIXEDCOLS;
  if (f >= 0) and (f <= High(FMatrix.Folders)) and (r >= 0) then
  begin
    if r < FMatrix.MaxLevel then
      a := Ancestor(f, r + 1)
    else
      a := f;
    if a >= 0 then
    begin
      h := FMatrix.Folders[a].Path;
      if FMatrix.Folders[a].Protected then
        h := h + LineEnding + _('Chặn kế thừa – không nhận quyền từ thư mục cha');
      if FMatrix.Folders[a].Err <> 0 then
        h := h + LineEnding + _('Không đọc được danh sách quyền (mã ') + IntToStr(FMatrix.Folders[a].Err) + ')';
      if FMatrix.Folders[a].HiddenCount > 0 then
        h := h + LineEnding + _('Bao gồm ') + IntToStr(FMatrix.Folders[a].HiddenCount) + _(' thư mục con: ') +
          FMatrix.Folders[a].HiddenKids;
    end;
  end;
  if h <> Grid.Hint then
  begin
    Grid.Hint := h;
    Application.CancelHint;
  end;
end;

procedure TPermPanel.ExportClick(Sender: TObject);
var
  dlg: TSaveDialog;
  fn: string;
begin
  if FMatrix = nil then
    Exit;
  dlg := TSaveDialog.Create(Self);
  try
    dlg.Title := _('Xuất ma trận phân quyền');
    dlg.Filter := _('Excel – bảng ma trận có màu (*.xlsx)|*.xlsx|HTML – bảng ma trận (*.html)|*.html|') +
      _('CSV – dạng dọc để lọc, pivot (*.csv)|*.csv');
    dlg.DefaultExt := 'xlsx';
    dlg.FileName := 'tFolderAudit_' + IfThen(IsVi, 'phanquyen', 'permissions') + '_' + SafeFileName(ExtractFileName(ExcludeTrailingPathDelimiter(FMatrix.Root))) +
      '_' + FormatDateTime('yyyy-mm-dd', Now);
    if FSettings.ExportDir <> '' then
      dlg.InitialDir := FSettings.ExportDir;
    dlg.Options := dlg.Options + [ofOverwritePrompt];
    if not dlg.Execute then
      Exit;
    case dlg.FilterIndex of
      2: fn := ChangeFileExt(dlg.FileName, '.html');
      3: fn := ChangeFileExt(dlg.FileName, '.csv');
    else
      fn := ChangeFileExt(dlg.FileName, '.xlsx');
    end;
    FSettings.ExportDir := ExtractFileDir(fn);
    FSettings.PermHead.Clean := ChkClean.Checked;
    FMatrix.Opt.Head := FSettings.PermHead;
    try
      case dlg.FilterIndex of
        2: WritePermHtml(FMatrix, fn);
        3: WritePermCsv(FMatrix, fn);
      else
        WritePermXlsx(FMatrix, fn);
      end;
      LblDetail.Caption := _('Đã xuất: ') + fn;
      ShellOpen(fn);
    except
      on E: Exception do
        MessageDlg(_('Không ghi được file: ') + E.Message, mtError, [mbOK], 0);
    end;
  finally
    dlg.Free;
  end;
end;

end.
