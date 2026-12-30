{ tFolderAudit – thẻ Tìm file › Theo loại.
  Cơ bản (miễn phí): chọn nhóm (Video, Ảnh, Nhạc…) → liệt kê file theo đuôi, từ kết quả quét (không đọc file).
  Nhận diện loại thật (PRO): đọc phần đầu file ở luồng nền (tfa_ftype) → loại thật, đuôi sai, không đuôi, giả dạng,
  nội dung không khớp; thông tin ảnh / video; Sửa đuôi (có nhật ký type-log\, hoàn tác được). }
unit tfa_typepanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms, Types, Menus, LCLType, Clipbrd,
  laz.VirtualTrees, tfa_model, tfa_profiles, tfa_ui, tfa_ftype;

type
  TGetTypeRootFunc = function: TDirNode of object;

  TFtThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Items: TFtItemArray;
    Opt: TFtOptions;
    Cancel: Boolean;
    PDone, PTotal, PBytes: Int64;
    procedure Prog(Done, Total, Bytes: Int64);
  end;

  { TTypePanel }

  TTypePanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FGetRoot: TGetTypeRootFunc;
    FOnModel: TNotifyEvent;
    FItems: TFtItemArray;
    FView: array of Integer;
    FHasResult, FRealDone: Boolean;
    FThread: TFtThread;
    FOld: TFtThread;
    Bar1, InfoBar, Note: TPanel;
    CbGroup, CbMin, CbShow: TComboBox;
    ChkReal: TCheckBox;
    EdName: TEdit;
    LblShow: TLabel;
    BtnRun, BtnStop, BtnExport, BtnFix: TTfaButton;
    LblInfo: TLabel;
    Prog: TProgressBar;
    Tree: TLazVirtualStringTree;
    PopTree: TPopupMenu;
    MiOpenItem, MiFixOne: TMenuItem;
    Timer: TTimer;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure LayoutInfo(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure TimerTick(Sender: TObject);
    procedure RealChange(Sender: TObject);
    procedure ShowChange(Sender: TObject);
    procedure NameChange(Sender: TObject);
    procedure ExportClick(Sender: TObject);
    procedure FixClick(Sender: TObject);
    procedure FixOneClick(Sender: TObject);
    procedure UndoClick(Sender: TObject);
    procedure DoFix(const Idx: array of Integer);
    function ReadOptions: TFtOptions;
    function ItemOf(Node: PVirtualNode): PFtItem;
    function FixableInView: TIntegerDynArray;
    procedure BuildView;
    procedure SortView;
    procedure FillShow;
    procedure UpdateInfo;
    procedure UpdateButtons;
    procedure TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      TextType: TVSTTextType; var CellText: String);
    procedure TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType);
    procedure TreeHeaderClick(Sender: TVTHeader; HitInfo: TVTHeaderHitInfo);
    procedure TreeGetHint(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      var LineBreakStyle: TVTTooltipLineBreakStyle; var HintText: String);
    procedure TreeDblClick(Sender: TObject);
    procedure PopTreePopup(Sender: TObject);
    procedure MiOpen(Sender: TObject);
    procedure MiReveal(Sender: TObject);
    procedure MiCopy(Sender: TObject);
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings; AGetRoot: TGetTypeRootFunc);
    destructor Destroy; override;
    procedure Reset;
    procedure StopAndWait;
    function Busy: Boolean;
    { chụp ảnh tự động / mở từ chỗ khác: Group = khoá nhóm ('' = tất cả), Real = nhận diện loại thật }
    procedure Run(const Group: string; AReal: Boolean);
    property OnModelChanged: TNotifyEvent read FOnModel write FOnModel;
  end;

implementation

uses
  Math, StrUtils, LCLIntf, tfa_i18n, tfa_fmt, tfa_sys, tfa_dup, tfa_dupact, tfa_pro, tfa_proform, tfa_services;

type
  { giữ lần nhận diện loại thật đang chạy + kết quả đang xem khi dựng lại cửa sổ chính – tfa_services }
  TTypePark = class(TSvcThreadPark)
    Items: TFtItemArray;
    HasResult, RealDone: Boolean;
    Show: Integer;
    procedure StopThread; override;
  end;

const
  PARK_TYPE = 'typepanel';  {noi18n}

procedure TTypePark.StopThread;
begin
  TFtThread(Th).Cancel := True;
end;


const
  MIN_SIZES: array[0..5] of string = ('0 B', '100 KB', '1 MB', '10 MB', '100 MB', '1 GB');
  COL_NAME = 0; COL_SIZE = 1; COL_DATE = 2; COL_DIR = 3; COL_GROUP = 4; COL_REAL = 5; COL_STATUS = 6; COL_INFO = 7;

{ ---------- luồng ---------- }

procedure TFtThread.Prog(Done, Total, Bytes: Int64);
begin
  PDone := Done;
  PTotal := Total;
  PBytes := Bytes;
end;

procedure TFtThread.Execute;
begin
  try
    FtDetectAll(Items, Opt, @Cancel, @Prog);
  except
    // lỗi bất ngờ: giữ phần đã nhận diện
  end;
end;

{ ---------- panel ---------- }

function MkLbl(AParent: TWinControl; const Cap: string): TLabel;
begin
  Result := TLabel.Create(AParent);
  Result.Parent := AParent;
  Result.ShowAccelChar := False;
  Result.Caption := Cap;
  Result.Font.Name := UIFontHead;
  Result.Font.Style := [fsBold];
  Result.Font.Color := ClrInk;
end;

function MkBtn(AParent: TWinControl; AKind: TBtnKind; const Cap, AIcon: string; AClick: TNotifyEvent): TTfaButton;
begin
  Result := TTfaButton.Create(AParent);
  Result.Parent := AParent;
  Result.Kind := AKind;
  Result.Caption := Cap;
  Result.Icon := AIcon;
  Result.OnClick := AClick;
  Result.ShowHint := True;
  if Cap <> '' then
    Result.FitWidth;
end;

constructor TTypePanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings;
  AGetRoot: TGetTypeRootFunc);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  FSettings := ASettings;
  FGetRoot := AGetRoot;
  BevelOuter := bvNone;
  Color := clWhite;
  BuildUI;
  UpdateInfo;
  UpdateButtons;
  TakeParked;
end;

{ dựng lại cửa sổ chính: nhận lần đọc đang chạy / kết quả đang xem }
procedure TTypePanel.TakeParked;
var
  pk: TTypePark;
  done: Boolean;
  sh: Integer;
begin
  pk := TTypePark(SvcTake(PARK_TYPE));
  if pk = nil then
    Exit;
  try
    FItems := pk.Items;
    FHasResult := pk.HasResult;
    FRealDone := pk.RealDone;
    sh := pk.Show;
    FThread := TFtThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  if FThread <> nil then
  begin
    Prog.Position := 0;
    Prog.Visible := True;
    LayoutInfo(nil);
    UpdateButtons;
    Timer.Enabled := True;
    TimerTick(nil);
    if done then
      ThreadDone(FThread);
  end
  else if FHasResult then
  begin
    FillShow;
    if (sh >= 0) and (sh < CbShow.Items.Count) then
      CbShow.ItemIndex := sh;
    BuildView;
  end;
end;

destructor TTypePanel.Destroy;
var
  pk: TTypePark;
begin
  if SvcRebuilding then
  begin
    pk := TTypePark.Create;
    pk.Hold(FThread);
    FThread := nil;
    if Tree <> nil then
      Tree.Clear;
    pk.Items := FItems;
    FItems := nil;
    FView := nil;
    pk.HasResult := FHasResult;
    pk.RealDone := FRealDone;
    pk.Show := CbShow.ItemIndex;
    SvcPark(PARK_TYPE, pk);
  end;
  StopAndWait;
  if Tree <> nil then
    Tree.Clear;
  inherited Destroy;
end;

function TTypePanel.Busy: Boolean;
begin
  Result := FThread <> nil;
end;

procedure TTypePanel.StopAndWait;
begin
  if Timer = nil then
    Exit;
  if FThread <> nil then
  begin
    FThread.Cancel := True;
    FThread.OnTerminate := nil;
    FThread.WaitFor;
    FreeAndNil(FThread);
    Timer.Enabled := False;
    Prog.Visible := False;
  end;
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
end;

procedure TTypePanel.Reset;
begin
  StopAndWait;
  Tree.Clear;
  FItems := nil;
  FView := nil;
  FHasResult := False;
  FRealDone := False;
  FillShow;
  UpdateInfo;
  UpdateButtons;
end;

procedure TTypePanel.BuildUI;
var
  i: Integer;
  l: TLabel;
  mi: TMenuItem;

  procedure AddTreeCol(const Cap: string; W: Integer; Right: Boolean);
  begin
    with Tree.Header.Columns.Add do
    begin
      Text := Cap;
      Width := W;
      if Right then
        Alignment := taRightJustify;
    end;
  end;

  function NewMi(const Cap, AIcon: string; AClick: TNotifyEvent): TMenuItem;
  begin
    Result := TMenuItem.Create(PopTree);
    Result.Caption := Cap;
    Result.OnClick := AClick;
    if AIcon <> '' then
      Result.ImageIndex := AddIconToList(PopTree.Images, AIcon, 'D');
    PopTree.Items.Add(Result);
  end;

begin
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(80);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar;
  l := MkLbl(Bar1, _('Nhóm'));
  l.Tag := 1;
  CbGroup := TComboBox.Create(Self);
  CbGroup.Parent := Bar1;
  CbGroup.Style := csDropDownList;
  CbGroup.DropDownCount := 22;
  CbGroup.Items.Add(_('Tất cả nhóm'));
  for i := 0 to High(FT_GROUPS) do
    CbGroup.Items.Add(FtGroupName(i));
  CbGroup.Items.Add(_('Khác'));
  CbGroup.ItemIndex := EnsureRange(FSettings.VInt('type.group', 1), 0, CbGroup.Items.Count - 1);
  CbGroup.Hint := _('Video, ảnh, nhạc, tài liệu, nén, đĩa ảo, chương trình… – theo đuôi file (cơ bản) hoặc theo nội dung (nhận diện loại thật).');
  CbGroup.ShowHint := True;
  l := MkLbl(Bar1, _('Cỡ từ'));
  l.Tag := 2;
  CbMin := TComboBox.Create(Self);
  CbMin.Parent := Bar1;
  for i := 0 to High(MIN_SIZES) do
    CbMin.Items.Add(MIN_SIZES[i]);
  CbMin.Text := FSettings.VStr('type.min', '0 B');
  CbMin.Hint := _('Bỏ qua file nhỏ hơn cỡ này – gõ được, VD 50 MB');
  CbMin.ShowHint := True;
  ChkReal := TCheckBox.Create(Self);
  ChkReal.Parent := Bar1;
  ChkReal.Caption := _('Nhận diện loại thật (đọc đầu file)') + ProSuffix;
  ChkReal.Checked := FSettings.VBool('type.real', False) and ProAllowed(pfTypeReal);
  ChkReal.Hint := _('Đọc 64 KB đầu mỗi file để biết loại thật theo chữ ký nội dung – tìm được cả file đã đổi đuôi, không có đuôi,') +
    LineEnding + _('chương trình giả dạng ảnh / tài liệu, file hỏng hoặc bị mã hoá; kèm cỡ ảnh, ngày chụp, máy ảnh, cỡ & thời lượng video.');
  ChkReal.ShowHint := True;
  ChkReal.OnChange := @RealChange;
  l := MkLbl(Bar1, _('Hiện'));
  l.Tag := 3;
  LblShow := l;
  CbShow := TComboBox.Create(Self);
  CbShow.Parent := Bar1;
  CbShow.Style := csDropDownList;
  CbShow.OnChange := @ShowChange;
  EdName := TEdit.Create(Self);
  EdName.Parent := Bar1;
  EdName.TextHint := _('lọc theo tên / thư mục…');
  EdName.OnChange := @NameChange;

  BtnRun := MkBtn(Bar1, bkPrimary, _('Tìm'), 'scan-search', @RunClick);
  BtnRun.Hint := _('Tìm theo nhóm đã chọn trong kết quả quét hiện tại (chỉ đọc)');
  BtnStop := MkBtn(Bar1, bkLight, _('Dừng'), 'square', @StopClick);
  BtnExport := MkBtn(Bar1, bkLight, _('Xuất CSV'), 'sheet', @ExportClick);
  BtnFix := MkBtn(Bar1, bkWarn, _('Sửa đuôi…'), 'file-pen', @FixClick);
  BtnFix.Hint := _('Đổi đuôi các file "Đuôi sai" / "Không có đuôi" đang hiện về đúng loại (VD phim.dat → phim.mp4). Có nhật ký, hoàn tác được. Không bao giờ đổi thành đuôi chương trình.');

  InfoBar := TPanel.Create(Self);
  InfoBar.Parent := Self;
  InfoBar.Align := alTop;
  InfoBar.Top := Bar1.Height;
  InfoBar.Height := S(30);
  InfoBar.BevelOuter := bvNone;
  InfoBar.Color := HexToColor('#F8FAFC');
  InfoBar.OnResize := @LayoutInfo;
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := InfoBar;
  LblInfo.ShowAccelChar := False;
  LblInfo.Font.Color := ClrText;
  LblInfo.AutoSize := False;
  LblInfo.Layout := tlCenter;
  Prog := TProgressBar.Create(Self);
  Prog.Parent := InfoBar;
  Prog.Visible := False;
  Prog.Max := 1000;

  Note := TPanel.Create(Self);
  Note.Parent := Self;
  Note.Align := alBottom;
  Note.Height := S(26);
  Note.BevelOuter := bvNone;
  Note.Color := HexToColor('#FFFBEB');
  Note.Font.Color := HexToColor('#92400E');
  Note.Alignment := taLeftJustify;
  Note.Caption := '   ' + _('Chỉ đọc. "Giả dạng" = chương trình / script mang đuôi ảnh, tài liệu, tên hai đuôi – đừng mở, kiểm tra bằng phần mềm diệt virus. "Nội dung không khớp" + dữ liệu ngẫu nhiên có thể là dấu hiệu mã độc tống tiền.');

  Tree := TLazVirtualStringTree.Create(Self);
  Tree.Parent := Self;
  Tree.Align := alClient;
  Tree.BorderStyle := bsNone;
  Tree.NodeDataSize := 0;
  Tree.DefaultNodeHeight := S(24);
  Tree.Header.Height := S(28);
  Tree.Header.Options := [hoVisible, hoColumnResize, hoDblClickResize, hoShowHint, hoShowSortGlyphs];
  Tree.Header.Font.Name := UIFontHead;
  Tree.Header.Font.Style := [fsBold];
  Tree.Header.ParentFont := False;
  Tree.Font.Name := UIFontBody;
  Tree.Font.Size := FS(9);
  Tree.TreeOptions.PaintOptions := [toThemeAware, toUseBlendedImages, toHotTrack, toUseExplorerTheme, toHideFocusRect];
  Tree.TreeOptions.SelectionOptions := [toFullRowSelect, toRightClickSelect, toMultiSelect];
  Tree.TreeOptions.MiscOptions := [toFullRepaintOnResize, toWheelPanning];
  Tree.HintMode := hmTooltip;
  Tree.ShowHint := True;
  AddTreeCol(_('Tên file'), S(260), False);
  AddTreeCol(_('Dung lượng'), S(90), True);
  AddTreeCol(_('Sửa lần cuối'), S(118), False);
  AddTreeCol(_('Thư mục'), S(260), False);
  AddTreeCol(_('Nhóm theo đuôi'), S(130), False);
  AddTreeCol(_('Loại thật'), S(170), False);
  AddTreeCol(_('Trạng thái'), S(150), False);
  AddTreeCol(_('Thông tin'), S(240), False);
  Tree.Header.SortColumn := COL_SIZE;
  Tree.Header.SortDirection := sdDescending;
  Tree.OnGetText := @TreeGetText;
  Tree.OnPaintText := @TreePaintText;
  Tree.OnHeaderClick := @TreeHeaderClick;
  Tree.OnGetHint := @TreeGetHint;
  Tree.OnDblClick := @TreeDblClick;
  PopTree := TPopupMenu.Create(Self);
  PopTree.Images := MakeImageList(Self, S(16));
  PopTree.OnPopup := @PopTreePopup;
  MiOpenItem := NewMi(_('Mở file'), 'external-link', @MiOpen);
  NewMi(_('Mở thư mục chứa'), 'folder-open', @MiReveal);
  mi := NewMi(_('Sao chép đường dẫn'), 'copy', @MiCopy);
  mi.ShortCut := ShortCut(VK_C, [ssCtrl]);
  PopTree.Items.AddSeparator;
  MiFixOne := NewMi(_('Sửa đuôi các file đang chọn'), 'file-pen', @FixOneClick);
  NewMi(_('Hoàn tác lần sửa đuôi gần nhất…'), 'undo-2', @UndoClick);
  Tree.PopupMenu := PopTree;

  Timer := TTimer.Create(Self);
  Timer.Interval := 250;
  Timer.Enabled := False;
  Timer.OnTimer := @TimerTick;
  FillShow;
end;

procedure TTypePanel.LayoutBar(Sender: TObject);
var
  x, y, h, bx: Integer;

  function LblTag(T: Integer): TControl;
  var
    k: Integer;
  begin
    Result := nil;
    for k := 0 to Bar1.ControlCount - 1 do
      if (Bar1.Controls[k] is TLabel) and (Bar1.Controls[k].Tag = T) then
        Exit(Bar1.Controls[k]);
  end;

  procedure Pair(T: Integer; C: TControl; W: Integer);
  var
    l: TControl;
  begin
    l := LblTag(T);
    if l <> nil then
      l.Visible := C.Visible;
    if not C.Visible then
      Exit;
    if l <> nil then
    begin
      l.SetBounds(x, y + S(5), TLabel(l).Canvas.TextWidth(TLabel(l).Caption) + S(4), S(20));
      x := x + l.Width + S(4);
    end;
    C.SetBounds(x, y, W, h);
    x := x + W + S(14);
  end;

begin
  if not Bar1.HandleAllocated then
    Exit;
  h := S(28);
  y := S(8);
  x := S(10);
  Pair(1, CbGroup, S(210));
  Pair(2, CbMin, S(90));
  ChkReal.SetBounds(x, y + S(3), Bar1.Canvas.TextWidth(ChkReal.Caption) + S(30), S(22));
  bx := Bar1.Width - S(10) - BtnFix.Width;
  BtnFix.SetBounds(bx, y - S(1), BtnFix.Width, S(30));
  bx := bx - S(8) - BtnExport.Width;
  BtnExport.SetBounds(bx, y - S(1), BtnExport.Width, S(30));
  bx := Max(x + ChkReal.Width + S(8), bx - S(8) - BtnRun.Width - BtnStop.Width - S(8));
  BtnRun.SetBounds(bx, y - S(1), BtnRun.Width, S(30));
  BtnStop.SetBounds(bx + BtnRun.Width + S(8), y - S(1), BtnStop.Width, S(30));
  y := y + h + S(8);
  x := S(10);
  Pair(3, CbShow, S(300));
  EdName.SetBounds(x, y, S(240), h);
end;

procedure TTypePanel.LayoutInfo(Sender: TObject);
begin
  if Prog.Visible then
  begin
    Prog.SetBounds(InfoBar.Width - S(230), (InfoBar.Height - S(14)) div 2, S(220), S(14));
    LblInfo.SetBounds(S(12), 0, InfoBar.Width - S(250), InfoBar.Height);
  end
  else
    LblInfo.SetBounds(S(12), 0, InfoBar.Width - S(24), InfoBar.Height);
end;

function TTypePanel.ReadOptions: TFtOptions;
begin
  Result := Default(TFtOptions);
  if CbGroup.ItemIndex > 0 then
  begin
    if CbGroup.ItemIndex - 1 <= High(FT_GROUPS) then
      Result.Groups := FT_GROUPS[CbGroup.ItemIndex - 1].Key
    else
      Result.Groups := 'other';
  end;
  Result.MinSize := ParseSizeText(CbMin.Text, 0);
  Result.Real := ChkReal.Checked;
  Result.UseCache := True;
end;

procedure TTypePanel.RealChange(Sender: TObject);
begin
  if ChkReal.Checked and not ProAllowed(pfTypeReal) then
  begin
    ChkReal.Checked := False;
    ProLockedDlg(pfTypeReal);
  end;
  FSettings.SetVBool('type.real', ChkReal.Checked);
  FillShow;
end;

{ ô "Hiện" – chỉ có nghĩa sau khi nhận diện loại thật }
procedure TTypePanel.FillShow;
var
  keep: Integer;

  function C(S: Integer): string;
  begin
    Result := ' (' + FmtInt(FtCountStatus(FItems, S)) + ')';
  end;

  function Issues: Integer;
  var
    i: Integer;
  begin
    Result := 0;
    for i := 0 to High(FItems) do
      if FtIsIssue(FItems[i].Status) then
        Inc(Result);
  end;

begin
  keep := CbShow.ItemIndex;
  CbShow.Items.BeginUpdate;
  try
    CbShow.Items.Clear;
    if FRealDone then
    begin
      CbShow.Items.Add(_('Tất cả file') + ' (' + FmtInt(Length(FItems)) + ')');
      CbShow.Items.Add(_('Có vấn đề') + ' (' + FmtInt(Issues) + ')');
      CbShow.Items.Add(_('Đuôi sai') + C(TS_WRONG));
      CbShow.Items.Add(_('Không có đuôi') + C(TS_NOEXT));
      CbShow.Items.Add(_('Giả dạng – nguy hiểm') + C(TS_DISGUISE));
      CbShow.Items.Add(_('Nội dung không khớp đuôi') + C(TS_MISMATCH));
      CbShow.Items.Add(_('Không đọc / không nhận diện được') + ' (' +
        FmtInt(FtCountStatus(FItems, TS_SKIP) + FtCountStatus(FItems, TS_UNKNOWN) + FtCountStatus(FItems, TS_EMPTY)) + ')');
    end
    else
      CbShow.Items.Add(_('Tất cả file'));
  finally
    CbShow.Items.EndUpdate;
  end;
  CbShow.ItemIndex := EnsureRange(keep, 0, CbShow.Items.Count - 1);
  CbShow.Enabled := FRealDone;
end;

procedure TTypePanel.ShowChange(Sender: TObject);
begin
  BuildView;
end;

procedure TTypePanel.NameChange(Sender: TObject);
begin
  BuildView;
end;

procedure TTypePanel.BuildView;
var
  i, n, f: Integer;
  q, s: string;
begin
  f := Max(0, CbShow.ItemIndex);
  if not FRealDone then
    f := TF_ALL;
  q := LowerCase(Trim(EdName.Text));
  SetLength(FView, Length(FItems));
  n := 0;
  for i := 0 to High(FItems) do
  begin
    if not FtPassFilter(FItems[i].Status, f) then
      Continue;
    if q <> '' then
    begin
      s := LowerCase(FItems[i].Dir.Files[FItems[i].Idx].Name + ' ' + FItems[i].Dir.FullPath);
      if Pos(q, s) = 0 then
        Continue;
    end;
    FView[n] := i;
    Inc(n);
  end;
  SetLength(FView, n);
  SortView;
  Tree.BeginUpdate;
  try
    // cột của nhận diện loại thật chỉ hiện khi đã nhận diện
    for i := COL_REAL to COL_INFO do
      if FRealDone then
        Tree.Header.Columns[i].Options := Tree.Header.Columns[i].Options + [coVisible]
      else
        Tree.Header.Columns[i].Options := Tree.Header.Columns[i].Options - [coVisible];
    Tree.Clear;
    Tree.RootNodeCount := Length(FView);
  finally
    Tree.EndUpdate;
  end;
  UpdateInfo;
  UpdateButtons;
end;

procedure TTypePanel.SortView;
var
  col: Integer;
  desc: Boolean;

  function Cmp(A, B: Integer): Integer;
  var
    fa, fb: PFileItem;
  begin
    fa := @FItems[A].Dir.Files[FItems[A].Idx];
    fb := @FItems[B].Dir.Files[FItems[B].Idx];
    case col of
      COL_SIZE: Result := CompareValue(fa^.Size, fb^.Size);
      COL_DATE: Result := CompareValue(fa^.MTime, fb^.MTime);
      COL_DIR: Result := CompareText(FItems[A].Dir.FullPath, FItems[B].Dir.FullPath);
      COL_GROUP: Result := CompareText(FtGroupName(FItems[A].ExtGroup), FtGroupName(FItems[B].ExtGroup));
      COL_REAL: Result := CompareText(FtRealName(FItems[A].Real), FtRealName(FItems[B].Real));
      COL_STATUS: Result := CompareValue(FItems[A].Status, FItems[B].Status);
      COL_INFO: Result := CompareText(FItems[A].Info, FItems[B].Info);
    else
      Result := CompareText(fa^.Name, fb^.Name);
    end;
    if Result = 0 then
      Result := CompareValue(fb^.Size, fa^.Size);
    if desc then
      Result := -Result;
  end;

  procedure QS(L, R: Integer);
  var
    i, j, p, t: Integer;
  begin
    repeat
      i := L;
      j := R;
      p := FView[(L + R) shr 1];
      repeat
        while Cmp(FView[i], p) < 0 do Inc(i);
        while Cmp(FView[j], p) > 0 do Dec(j);
        if i <= j then
        begin
          t := FView[i]; FView[i] := FView[j]; FView[j] := t;
          Inc(i);
          Dec(j);
        end;
      until i > j;
      if L < j then QS(L, j);
      L := i;
    until i >= R;
  end;

begin
  col := Tree.Header.SortColumn;
  desc := Tree.Header.SortDirection = sdDescending;
  if Length(FView) > 1 then
    QS(0, High(FView));
end;

procedure TTypePanel.TreeHeaderClick(Sender: TVTHeader; HitInfo: TVTHeaderHitInfo);
begin
  if HitInfo.Button <> mbLeft then
    Exit;
  if Tree.Header.SortColumn = HitInfo.Column then
  begin
    if Tree.Header.SortDirection = sdAscending then
      Tree.Header.SortDirection := sdDescending
    else
      Tree.Header.SortDirection := sdAscending;
  end
  else
  begin
    Tree.Header.SortColumn := HitInfo.Column;
    if HitInfo.Column in [COL_SIZE, COL_DATE] then
      Tree.Header.SortDirection := sdDescending
    else
      Tree.Header.SortDirection := sdAscending;
  end;
  SortView;
  Tree.Invalidate;
end;

procedure TTypePanel.Run(const Group: string; AReal: Boolean);
var
  g: Integer;
begin
  g := FtGroupIndex(Group);
  CbGroup.ItemIndex := g + 1;
  ChkReal.Checked := AReal and ProAllowed(pfTypeReal);
  RunClick(nil);
end;

procedure TTypePanel.RunClick(Sender: TObject);
var
  root: TDirNode;
  o: TFtOptions;
begin
  if Busy then
    Exit;
  root := nil;
  if Assigned(FGetRoot) then
    root := FGetRoot();
  if root = nil then
  begin
    LblInfo.Caption := _('Hãy quét một ổ đĩa / thư mục trước (nút Quét ở trên), rồi bấm Tìm.');
    Exit;
  end;
  o := ReadOptions;
  if o.Real and not ProAllowed(pfTypeReal) then
  begin
    ChkReal.Checked := False;
    ProLockedDlg(pfTypeReal);
    Exit;
  end;
  FSettings.SetVInt('type.group', CbGroup.ItemIndex);
  FSettings.SetV('type.min', CbMin.Text);
  FSettings.Save;
  FreeAndNil(FOld);
  Tree.Clear;
  FView := nil;
  FItems := FtCollect(root, o);
  FHasResult := True;
  FRealDone := False;
  if not o.Real then
  begin
    FillShow;
    BuildView;
    Exit;
  end;
  FThread := TFtThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.Items := FItems;
  FItems := nil;
  FThread.Opt := o;
  FThread.OnTerminate := @ThreadDone;
  Prog.Position := 0;
  Prog.Visible := True;
  LayoutInfo(nil);
  LblInfo.Caption := Format(_('Đang đọc phần đầu %s file…'), [FmtInt(Length(FThread.Items))]);
  UpdateButtons;
  Timer.Enabled := True;
  FThread.Start;
end;

procedure TTypePanel.StopClick(Sender: TObject);
begin
  if FThread <> nil then
    FThread.Cancel := True;
end;

procedure TTypePanel.TimerTick(Sender: TObject);
var
  t: TFtThread;
begin
  t := FThread;
  if t = nil then
    Exit;
  LblInfo.Caption := Format(_('Nhận diện loại thật: %s / %s file · đã đọc %s'), [FmtInt(t.PDone), FmtInt(t.PTotal), FmtSize(t.PBytes)]);
  if t.PTotal > 0 then
    Prog.Position := Round(t.PDone * 1000 / t.PTotal);
end;

procedure TTypePanel.ThreadDone(Sender: TObject);
var
  o: TFtOptions;
begin
  Timer.Enabled := False;
  Prog.Visible := False;
  LayoutInfo(nil);
  if FThread = nil then
    Exit;
  FItems := FThread.Items;
  o := FThread.Opt;
  FThread.Items := nil;
  FreeAndNil(FOld);
  FOld := FThread;
  FThread := nil;
  FtFilterGroups(FItems, o.Groups);
  FRealDone := True;
  FillShow;
  // nhóm "Tất cả": mặc định chỉ hiện file có vấn đề
  if (o.Groups = '') and (CbShow.Items.Count > 1) then
    CbShow.ItemIndex := 1;
  BuildView;
end;

procedure TTypePanel.UpdateInfo;
var
  sz: Int64;
  i: Integer;
  s: string;
begin
  if not FHasResult then
  begin
    LblInfo.Caption := _('Chọn nhóm (Video, Ảnh, Nhạc, Tài liệu…) rồi bấm Tìm. Bật "Nhận diện loại thật" để tìm cả file đã đổi đuôi, file giả dạng, file hỏng.');
    Exit;
  end;
  sz := 0;
  for i := 0 to High(FView) do
    Inc(sz, FItems[FView[i]].Dir.Files[FItems[FView[i]].Idx].Size);
  s := Format(_('%s file · %s'), [FmtInt(Length(FView)), FmtSize(sz)]);
  if Length(FView) <> Length(FItems) then
    s := s + Format(_(' (đang lọc – tổng %s file)'), [FmtInt(Length(FItems))]);
  if FRealDone then
    s := s + ' · ' + Format(_('đuôi sai %s · không đuôi %s · giả dạng %s · không khớp %s'),
      [FmtInt(FtCountStatus(FItems, TS_WRONG)), FmtInt(FtCountStatus(FItems, TS_NOEXT)),
       FmtInt(FtCountStatus(FItems, TS_DISGUISE)), FmtInt(FtCountStatus(FItems, TS_MISMATCH))]);
  LblInfo.Caption := s;
  LblInfo.Hint := FtSummary(FItems);
  LblInfo.ShowHint := True;
end;

procedure TTypePanel.UpdateButtons;
begin
  BtnRun.Enabled := not Busy;
  BtnStop.Enabled := Busy;
  BtnExport.Enabled := FHasResult and not Busy and (Length(FView) > 0);
  BtnFix.Enabled := FRealDone and not Busy and (Length(FixableInView) > 0);
  CbGroup.Enabled := not Busy;
  ChkReal.Enabled := not Busy;
  LblShow.Enabled := FRealDone;
end;

function TTypePanel.ItemOf(Node: PVirtualNode): PFtItem;
begin
  Result := nil;
  if (Node = nil) or (Integer(Node^.Index) > High(FView)) then
    Exit;
  Result := @FItems[FView[Node^.Index]];
end;

procedure TTypePanel.TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  TextType: TVSTTextType; var CellText: String);
var
  it: PFtItem;
  f: PFileItem;
begin
  CellText := '';
  it := ItemOf(Node);
  if it = nil then
    Exit;
  f := @it^.Dir.Files[it^.Idx];
  case Column of
    COL_NAME: CellText := f^.Name;
    COL_SIZE: CellText := FmtSize(f^.Size);
    COL_DATE: CellText := FormatDateTime('dd"/"mm"/"yyyy hh:nn', f^.MTime);
    COL_DIR: CellText := it^.Dir.FullPath;
    COL_GROUP: CellText := FtGroupName(it^.ExtGroup);
    COL_REAL:
      if it^.Real >= 0 then
        CellText := FtRealName(it^.Real)
      else if it^.Status <> TS_NONE then
        CellText := '–';
    COL_STATUS: CellText := FtStatusName(it^.Status);
    COL_INFO: CellText := it^.Info;
  end;
end;

procedure TTypePanel.TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; TextType: TVSTTextType);
var
  it: PFtItem;
begin
  it := ItemOf(Node);
  if (it = nil) or (Column <> COL_STATUS) and (Column <> COL_NAME) then
    Exit;
  case it^.Status of
    TS_DISGUISE:
      begin
        TargetCanvas.Font.Color := HexToColor('#DC2626');
        TargetCanvas.Font.Style := [fsBold];
      end;
    TS_WRONG, TS_NOEXT, TS_MISMATCH:
      if Column = COL_STATUS then
        TargetCanvas.Font.Color := HexToColor('#C2410C');
    TS_OK:
      if Column = COL_STATUS then
        TargetCanvas.Font.Color := HexToColor('#15803D');
    TS_UNKNOWN, TS_SKIP, TS_EMPTY:
      if Column = COL_STATUS then
        TargetCanvas.Font.Color := HexToColor('#64748B');
  end;
end;

procedure TTypePanel.TreeGetHint(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  var LineBreakStyle: TVTTooltipLineBreakStyle; var HintText: String);
var
  it: PFtItem;
  fx: string;
begin
  HintText := '';
  it := ItemOf(Node);
  if it = nil then
    Exit;
  HintText := FtPath(it^);
  if it^.Note <> '' then
    HintText := HintText + LineEnding + FtStatusName(it^.Status) + ': ' + it^.Note;
  fx := FtFixedName(it^);
  if fx <> '' then
    HintText := HintText + LineEnding + _('Sửa đuôi → ') + fx;
end;

procedure TTypePanel.TreeDblClick(Sender: TObject);
begin
  MiReveal(nil);
end;

procedure TTypePanel.PopTreePopup(Sender: TObject);
var
  it: PFtItem;
begin
  it := ItemOf(Tree.FocusedNode);
  // không mở file giả dạng từ đây
  MiOpenItem.Enabled := (it <> nil) and (it^.Status <> TS_DISGUISE);
  MiFixOne.Enabled := FRealDone and not Busy;
end;

procedure TTypePanel.MiOpen(Sender: TObject);
var
  it: PFtItem;
begin
  it := ItemOf(Tree.FocusedNode);
  if (it <> nil) and (it^.Status <> TS_DISGUISE) then
    ShellOpen(FtPath(it^));
end;

procedure TTypePanel.MiReveal(Sender: TObject);
var
  it: PFtItem;
begin
  it := ItemOf(Tree.FocusedNode);
  if it <> nil then
    RevealInExplorer(FtPath(it^));
end;

procedure TTypePanel.MiCopy(Sender: TObject);
var
  n: PVirtualNode;
  s: string;
  it: PFtItem;
begin
  s := '';
  n := Tree.GetFirstSelected;
  while n <> nil do
  begin
    it := ItemOf(n);
    if it <> nil then
      s := s + FtPath(it^) + LineEnding;
    n := Tree.GetNextSelected(n);
  end;
  if s <> '' then
    Clipboard.AsText := TrimRight(s);
end;

procedure TTypePanel.ExportClick(Sender: TObject);
var
  d: TSaveDialog;
  sel: TFtItemArray;
  i: Integer;
begin
  if Length(FView) = 0 then
    Exit;
  d := TSaveDialog.Create(Self);
  try
    d.Title := _('Xuất danh sách file theo loại');
    d.Filter := _('CSV (Excel)|*.csv');
    d.DefaultExt := 'csv';
    d.InitialDir := FSettings.ExportDir;
    d.FileName := 'tFolderAudit_' + IfThen(FRealDone, 'loai-that', 'theo-loai') + '_' + FormatDateTime('yyyy-mm-dd', Now) + '.csv';
    d.Options := d.Options + [ofOverwritePrompt];
    if not d.Execute then
      Exit;
    SetLength(sel, Length(FView));
    for i := 0 to High(FView) do
      sel[i] := FItems[FView[i]];
    FtWriteCsv(sel, d.FileName, ';');
    FSettings.ExportDir := ExtractFileDir(d.FileName);
    FSettings.Save;
    if FSettings.OpenAfter then
      ShellOpen(d.FileName);
    LblInfo.Caption := _('Đã xuất: ') + d.FileName;
  finally
    d.Free;
  end;
end;

function TTypePanel.FixableInView: TIntegerDynArray;
var
  i, n: Integer;
begin
  Result := nil;
  SetLength(Result, Length(FView));
  n := 0;
  for i := 0 to High(FView) do
    if FtFixedName(FItems[FView[i]]) <> '' then
    begin
      Result[n] := FView[i];
      Inc(n);
    end;
  SetLength(Result, n);
end;

procedure TTypePanel.FixClick(Sender: TObject);
begin
  DoFix(FixableInView);
end;

procedure TTypePanel.FixOneClick(Sender: TObject);
var
  n: PVirtualNode;
  a: array of Integer;
  k: Integer;
begin
  a := nil;
  n := Tree.GetFirstSelected;
  while n <> nil do
  begin
    if (Integer(n^.Index) <= High(FView)) and (FtFixedName(FItems[FView[n^.Index]]) <> '') then
    begin
      k := Length(a);
      SetLength(a, k + 1);
      a[k] := FView[n^.Index];
    end;
    n := Tree.GetNextSelected(n);
  end;
  if Length(a) = 0 then
  begin
    MessageDlg(_('Không có file nào sửa đuôi được trong các dòng đang chọn (chỉ sửa được "Đuôi sai" / "Không có đuôi", không sửa file giả dạng).'),
      mtInformation, [mbOK], 0);
    Exit;
  end;
  DoFix(a);
end;

function TypeLogDir: string;
begin
  Result := IncludeTrailingPathDelimiter(ConfigDir) + 'type-log';
end;

procedure TTypePanel.DoFix(const Idx: array of Integer);
var
  i, ok, fail: Integer;
  src, dst, nn, err, ex: string;
  log: TStringList;
  it: PFtItem;
begin
  if Length(Idx) = 0 then
    Exit;
  if not ProAllowed(pfTypeReal) then
  begin
    ProLockedDlg(pfTypeReal);
    Exit;
  end;
  it := @FItems[Idx[0]];
  ex := it^.Dir.Files[it^.Idx].Name + '  →  ' + FtFixedName(it^);
  if MessageDlg(_('Sửa đuôi'), Format(_('Đổi đuôi %s file về đúng loại thật?'), [FmtInt(Length(Idx))]) + LineEnding + LineEnding +
    _('VD: ') + ex + LineEnding + LineEnding +
    _('Chỉ đổi tên, không đụng nội dung. File đã tồn tại tên mới thì bỏ qua. Có nhật ký – hoàn tác được (chuột phải › Hoàn tác lần sửa đuôi gần nhất).'),
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  log := TStringList.Create;
  try
    ok := 0;
    fail := 0;
    for i := 0 to High(Idx) do
    begin
      it := @FItems[Idx[i]];
      nn := FtFixedName(it^);
      if nn = '' then
        Continue;
      src := FtPath(it^);
      dst := IncludeTrailingPathDelimiter(it^.Dir.FullPath) + nn;
      if FileExists(dst) then
      begin
        Inc(fail);
        Continue;
      end;
      if MoveOne(src, dst, err) then
      begin
        log.Add(src + #9 + dst);
        it^.Dir.Files[it^.Idx].Name := nn;
        it^.Ext := FtExtOf(nn);
        it^.ExtGroup := FtGroupOfExt(it^.Ext);
        FtJudge(it^, nn, it^.Dir.Files[it^.Idx].Size, 0);
        Inc(ok);
      end
      else
        Inc(fail);
    end;
    if log.Count > 0 then
    begin
      ForceDirectories(TypeLogDir);
      log.SaveToFile(IncludeTrailingPathDelimiter(TypeLogDir) + FormatDateTime('yyyy-mm-dd_hhnnss', Now) + '.tsv');
    end;
  finally
    log.Free;
  end;
  FillShow;
  BuildView;
  LblInfo.Caption := Format(_('Đã sửa đuôi %s file'), [FmtInt(ok)]) +
    IfThen(fail > 0, Format(_(' · bỏ qua %s file (tên mới đã có / không đổi được)'), [FmtInt(fail)]), '');
  if (ok > 0) and Assigned(FOnModel) then
    FOnModel(Self);
end;

procedure TTypePanel.UndoClick(Sender: TObject);
var
  sr: TSearchRec;
  last, p: string;
  log: TStringList;
  i, t, ok: Integer;
  a, b, err: string;
begin
  last := '';
  if FindFirst(IncludeTrailingPathDelimiter(TypeLogDir) + '*.tsv', faAnyFile, sr) = 0 then
  begin
    repeat
      if sr.Name > last then
        last := sr.Name;
    until FindNext(sr) <> 0;
    FindClose(sr);
  end;
  if last = '' then
  begin
    MessageDlg(_('Chưa có lần sửa đuôi nào để hoàn tác.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  p := IncludeTrailingPathDelimiter(TypeLogDir) + last;
  log := TStringList.Create;
  try
    log.LoadFromFile(p);
    if MessageDlg(_('Hoàn tác sửa đuôi'), Format(_('Đổi lại tên %s file của lần sửa đuôi %s?'), [FmtInt(log.Count), ChangeFileExt(last, '')]),
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;
    ok := 0;
    for i := log.Count - 1 downto 0 do
    begin
      t := Pos(#9, log[i]);
      if t = 0 then
        Continue;
      a := Copy(log[i], 1, t - 1);
      b := Copy(log[i], t + 1, MaxInt);
      if FileExists(b) and not FileExists(a) and MoveOne(b, a, err) then
        Inc(ok);
    end;
    RenameFile(p, ChangeFileExt(p, '.undone'));
  finally
    log.Free;
  end;
  MessageDlg(Format(_('Đã đổi lại tên %s file. Bấm Quét lại để cập nhật kết quả.'), [FmtInt(ok)]), mtInformation, [mbOK], 0);
  Reset;
  if (ok > 0) and Assigned(FOnModel) then
    FOnModel(Self);
end;

end.
