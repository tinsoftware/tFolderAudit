{ tFolderAudit – thẻ "Trùng lặp" (TrungLap): tìm file trùng chính xác trong kết quả quét (chạy nền), xem theo nhóm,
  theo nhóm dữ liệu, theo loại file; chọn bản giữ lại; xuất báo cáo HTML / CSV (bậc 1 – mặc định, chỉ đọc).
  Xử lý bản thừa (bậc 2–5: cách ly, Thùng rác, hard link, xoá) qua hộp thoại cảnh báo nghiêm trọng (tfa_dupwarn). }
unit tfa_duppanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms, Types, Menus, LCLType, Clipbrd,
  laz.VirtualTrees, tfa_model, tfa_report, tfa_profiles, tfa_ui, tfa_dup, tfa_dupname;

type
  TGetDirRootFunc = function: TDirNode of object;
  TGetUnitsFunc = function: TUnitRowArray of object;

  TDupThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Cands: TDupFileArray;
    R: TDupResult;
    Cancel: Boolean;
    Stage: Integer;
    PDone, PTotal, PBytes: Int64;
    procedure Prog(AStage: Integer; Done, Total, Bytes: Int64);
  end;

  TDupNode = record
    G, F: Integer;     // F = -1: dòng nhóm
  end;
  PDupNode = ^TDupNode;

  { TDupPanel }

  TDupPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FGetRoot: TGetDirRootFunc;
    FGetUnits: TGetUnitsFunc;
    FOnModel: TNotifyEvent;
    FR: TDupResult;
    FThread: TDupThread;
    FOld: TDupThread;       // luồng đã xong, giải phóng ở lần chạy sau
    FActCancel: Boolean;
    FActing: Boolean;
    FPendingReset: Boolean;   // Reset gọi lúc đang xử lý → làm khi xử lý xong
    Bar1, InfoBar, Note, Side: TPanel;
    CbMin, CbCat, CbKeep, CbMode, CbSim, CbPolicy, CbSort: TComboBox;
    ChkAcross: TCheckBox;
    EdPrefer: TEdit;
    BtnPrefer, BtnRun, BtnStop, BtnExport, BtnAct: TTfaButton;
    LblInfo: TLabel;
    Prog: TProgressBar;
    Tree: TLazVirtualStringTree;
    LvUnit, LvCat: TListView;
    LblUnit, LblCat: TLabel;
    PopExport, PopAct, PopTree: TPopupMenu;
    Timer: TTimer;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure LayoutInfo(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure OptChange(Sender: TObject);
    procedure KeepChange(Sender: TObject);
    procedure ModeChange(Sender: TObject);
    procedure PolicyChange(Sender: TObject);
    procedure SortChange(Sender: TObject);
    procedure MiIgnore(Sender: TObject);
    function CurMode: Integer;
    function CurPolicy: TSeriesPolicy;
    procedure ModeVisibility;
    procedure PreferClick(Sender: TObject);
    procedure ExportBtnClick(Sender: TObject);
    procedure ExportHtmlClick(Sender: TObject);
    procedure ExportCsvClick(Sender: TObject);
    procedure ActBtnClick(Sender: TObject);
    procedure ActClick(Sender: TObject);
    procedure UndoClick(Sender: TObject);
    procedure LogDirClick(Sender: TObject);
    procedure ActProgress(Done, Total: Integer; const Path: string);
    procedure ShowResult;
    procedure TakeParked;
    procedure FillStats;
    procedure UpdateInfo;
    procedure UpdateButtons;
    function ReadOptions: TDupOptions;
    function FileOf(Node: PVirtualNode): Integer;
    function RelDir(const Path: string): string;
    // cây
    procedure TreeInitNode(Sender: TBaseVirtualTree; ParentNode, Node: PVirtualNode;
      var InitialStates: TVirtualNodeInitStates);
    procedure TreeInitChildren(Sender: TBaseVirtualTree; Node: PVirtualNode; var ChildCount: Cardinal);
    procedure TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      TextType: TVSTTextType; var CellText: String);
    procedure TreeBeforeCellPaint(Sender: TBaseVirtualTree; TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; CellPaintMode: TVTCellPaintMode; CellRect: TRect; var ContentRect: TRect);
    procedure TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType);
    procedure TreeChecked(Sender: TBaseVirtualTree; Node: PVirtualNode);
    procedure TreeChecking(Sender: TBaseVirtualTree; Node: PVirtualNode; var NewState: TCheckState; var Allowed: Boolean);
    procedure TreeDblClick(Sender: TObject);
    procedure TreeGetHint(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      var LineBreakStyle: TVTTooltipLineBreakStyle; var HintText: String);
    procedure PopTreePopup(Sender: TObject);
    procedure MiKeep(Sender: TObject);
    procedure MiMarkAll(Sender: TObject);
    procedure MiUnmarkAll(Sender: TObject);
    procedure MiOpen(Sender: TObject);
    procedure MiReveal(Sender: TObject);
    procedure MiCopy(Sender: TObject);
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings; AGetRoot: TGetDirRootFunc;
      AGetUnits: TGetUnitsFunc);
    destructor Destroy; override;
    { mô hình cây đổi cấu trúc (quét mới, quét lại nhánh, xoá thư mục) → bỏ kết quả cũ }
    procedure Reset;
    { mô hình vừa cập nhật (xoá file ở thẻ khác…) → đánh dấu file không còn }
    procedure ModelRefreshed;
    procedure StopAndWait;
    function Busy: Boolean;
    { đang dời / xoá file (chạy trên luồng giao diện) → không được giải phóng mô hình }
    function Acting: Boolean;
    procedure Run;
    property OnModelChanged: TNotifyEvent read FOnModel write FOnModel;
  end;

implementation

uses
  Math, StrUtils, LCLIntf, tfa_i18n, tfa_fmt, tfa_sys, tfa_dupreport, tfa_dupact, tfa_dupwarn, tfa_brand, tfa_pro, tfa_proform, tfa_cost, tfa_services;

type
  { giữ lần tìm trùng đang chạy + kết quả đang xem (cả bản đã đánh dấu) khi dựng lại cửa sổ chính – tfa_services }
  TDupPark = class(TSvcThreadPark)
    R: TDupResult;
    procedure StopThread; override;
    destructor Destroy; override;
  end;

const
  PARK_DUP = 'duppanel';  {noi18n}

procedure TDupPark.StopThread;
begin
  TDupThread(Th).Cancel := True;
end;

destructor TDupPark.Destroy;
var
  tr: TDupResult;
begin
  tr := nil;
  if Th <> nil then
  begin
    StopThread;
    Th.WaitFor;
    tr := TDupThread(Th).R;
  end;
  inherited Destroy;
  tr.Free;
  R.Free;
end;


const
  MIN_SIZES: array[0..6] of string = ('0 B', '100 KB', '500 KB', '1 MB', '10 MB', '100 MB', '1 GB');
  // chính sách giữ chuỗi sao lưu có sẵn (ô xổ xuống) – gõ được chính sách khác: keep:N · age:N,M · 7d,4w,12m,2y
  POLICIES: array[0..7] of string = ('keep:3', 'keep:7', 'keep:14', 'keep:30', 'age:30,3', 'age:90,3', '7d,4w,12m,2y', '14d,8w,24m,5y');
  SIMS: array[0..6] of Integer = (100, 95, 90, 85, 80, 75, 70);

{ ---------- luồng ---------- }

procedure TDupThread.Prog(AStage: Integer; Done, Total, Bytes: Int64);
begin
  Stage := AStage;
  PDone := Done;
  PTotal := Total;
  PBytes := Bytes;
end;

procedure TDupThread.Execute;
begin
  try
    if R.Opt.Mode = DM_CONTENT then
      DupFind(Cands, R, @Cancel, @Prog)
    else
      DupFindByName(Cands, R, @Cancel);
    R.Ignored := DupApplyIgnore(R);
  except
    on E: Exception do
      R.Partial := True;
  end;
end;

{ ---------- panel ---------- }

constructor TDupPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings;
  AGetRoot: TGetDirRootFunc; AGetUnits: TGetUnitsFunc);
begin
  inherited Create(AOwner);
  Parent := AParent;   // cần có cửa sổ cha để đo chữ nút (FitWidth)
  Align := alClient;
  FSettings := ASettings;
  FGetRoot := AGetRoot;
  FGetUnits := AGetUnits;
  BevelOuter := bvNone;
  Color := clWhite;
  BuildUI;
  UpdateInfo;
  UpdateButtons;
  TakeParked;
end;

{ dựng lại cửa sổ chính: nhận lần tìm đang chạy / kết quả đang xem }
procedure TDupPanel.TakeParked;
var
  pk: TDupPark;
  done: Boolean;
  g: Integer;
  e: string;
begin
  pk := TDupPark(SvcTake(PARK_DUP));
  if pk = nil then
    Exit;
  try
    FR := pk.R;
    pk.R := nil;
    FThread := TDupThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  if FR <> nil then   // tên loại file của nhóm ghi bằng ngôn ngữ lúc tìm – đổi theo ngôn ngữ mới
    for g := 0 to High(FR.Groups) do
      if Length(FR.Groups[g].Files) > 0 then
      begin
        e := ExtractFileExt(FR.Groups[g].Files[0].Path);
        Delete(e, 1, 1);
        FR.Groups[g].Cat := FileCategory(e);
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
  else if FR <> nil then
    ShowResult;
end;

destructor TDupPanel.Destroy;
var
  pk: TDupPark;
begin
  if SvcRebuilding and not FActing then
  begin
    pk := TDupPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    if Tree <> nil then
      Tree.Clear;
    pk.R := FR;
    FR := nil;
    SvcPark(PARK_DUP, pk);
  end;
  StopAndWait;
  if Tree <> nil then
    Tree.Clear;
  FreeAndNil(FR);
  inherited Destroy;
end;

function TDupPanel.Busy: Boolean;
begin
  Result := (FThread <> nil) or FActing;
end;

function TDupPanel.Acting: Boolean;
begin
  Result := FActing;
end;

procedure TDupPanel.StopAndWait;
begin
  if Timer = nil then
    Exit;
  if FThread <> nil then
  begin
    FThread.Cancel := True;
    FThread.OnTerminate := nil;
    FThread.WaitFor;
    FThread.R.Free;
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

procedure TDupPanel.Reset;
begin
  FActCancel := True;
  if FActing then
  begin
    // đang xử lý (ProcessMessages) → không giải phóng FR giữa chừng, hoãn tới khi xong
    FPendingReset := True;
    Exit;
  end;
  FPendingReset := False;
  StopAndWait;
  Tree.Clear;
  FreeAndNil(FR);
  LvUnit.Items.Clear;
  LvCat.Items.Clear;
  UpdateInfo;
  UpdateButtons;
end;

procedure TDupPanel.ModelRefreshed;
var
  g, i: Integer;
  ch: Boolean;
begin
  if (FR = nil) or FActing then
    Exit;
  ch := False;
  for g := 0 to High(FR.Groups) do
    for i := 0 to High(FR.Groups[g].Files) do
      with FR.Groups[g].Files[i] do
        if (Status = DS_NONE) and (Dir <> nil) and (Idx < Dir.FileCount) and Dir.Files[Idx].Deleted then
        begin
          Status := DS_GONE;
          Mark := False;
          ch := True;
        end;
  if ch then
  begin
    Tree.Invalidate;
    FillStats;
    UpdateInfo;
  end;
end;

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

procedure AddCol(LV: TListView; const Cap: string; W: Integer; Right: Boolean);
var
  c: TListColumn;
begin
  c := LV.Columns.Add;
  c.Caption := Cap;
  c.Width := W;
  if Right then
    c.Alignment := taRightJustify;
end;

procedure TDupPanel.BuildUI;
var
  i: Integer;
  l: TLabel;
  sp: TSplitter;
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

  function NewMi(Menu: TPopupMenu; const Cap, AIcon: string; ATag: Integer; AClick: TNotifyEvent): TMenuItem;
  begin
    Result := TMenuItem.Create(Menu);
    Result.Caption := Cap;
    Result.Tag := ATag;
    Result.OnClick := AClick;
    if AIcon <> '' then
      Result.ImageIndex := AddIconToList(Menu.Images, AIcon, IfThen(ATag >= DA_QUAR, 'R', 'D')[1]);
    Menu.Items.Add(Result);
  end;

begin
  // ---- thanh tuỳ chọn ----
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(80);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar;
  l := MkLbl(Bar1, _('Cỡ tối thiểu'));
  l.Tag := 1;
  CbMin := TComboBox.Create(Self);
  CbMin.Parent := Bar1;
  for i := 0 to High(MIN_SIZES) do
    CbMin.Items.Add(MIN_SIZES[i]);
  CbMin.Text := StringReplace(FmtSize(FSettings.DupMinSize), ',0 ', ' ', []);
  if FSettings.DupMinSize = 500 * 1024 then
    CbMin.Text := '500 KB';
  CbMin.Hint := _('Bỏ qua file nhỏ hơn cỡ này (mặc định 500 KB) – gõ được, VD 2 MB');
  CbMin.ShowHint := True;
  CbMin.OnChange := @OptChange;
  l := MkLbl(Bar1, _('Loại file'));
  l.Tag := 2;
  CbCat := TComboBox.Create(Self);
  CbCat.Parent := Bar1;
  CbCat.Style := csDropDownList;
  CbCat.Items.Add(_('Tất cả loại file'));
  for i := 0 to High(DUP_CATS) do
    CbCat.Items.Add(_(DUP_CATS[i].Cat));
  CbCat.ItemIndex := 0;
  for i := 0 to High(DUP_CATS) do
    if SameText(FSettings.DupCat, DUP_CATS[i].Key) then
      CbCat.ItemIndex := i + 1;
  CbCat.OnChange := @OptChange;
  l := MkLbl(Bar1, _('Giữ lại bản'));
  l.Tag := 3;
  CbKeep := TComboBox.Create(Self);
  CbKeep.Parent := Bar1;
  CbKeep.Style := csDropDownList;
  for i := KEEP_OLDEST to KEEP_PREFER do
    CbKeep.Items.Add(KeepRuleName(i));
  CbKeep.ItemIndex := EnsureRange(FSettings.DupKeep, KEEP_OLDEST, KEEP_PREFER);
  CbKeep.Hint := _('Quy tắc chọn bản giữ lại trong mỗi nhóm (tên kiểu "Copy", "(1)", "Bản sao" luôn bị ưu tiên thấp).') +
    LineEnding + _('Đổi bất cứ lúc nào – không cần tìm lại. Chuột phải một file › Giữ lại bản này để chọn tay.');
  CbKeep.ShowHint := True;
  CbKeep.OnChange := @KeepChange;
  EdPrefer := TEdit.Create(Self);
  EdPrefer.Parent := Bar1;
  EdPrefer.Text := FSettings.DupPreferDir;
  EdPrefer.TextHint := _('thư mục ưu tiên giữ');
  EdPrefer.OnChange := @KeepChange;
  BtnPrefer := MkBtn(Bar1, bkLight, '', 'folder-open', @PreferClick);
  BtnPrefer.IconOnly := True;
  BtnPrefer.Width := S(30);
  BtnPrefer.Hint := _('Chọn thư mục ưu tiên giữ (VD thư mục lưu trữ chính thức)');
  // kiểu tìm (theo tên = PRO)
  l := MkLbl(Bar1, _('Kiểu tìm'));
  l.Tag := 4;
  CbMode := TComboBox.Create(Self);
  CbMode.Parent := Bar1;
  CbMode.Style := csDropDownList;
  for i := DM_CONTENT to DM_SERIES do
    CbMode.Items.Add(DupModeName(i) + IfThen(i > DM_CONTENT, '  · PRO'));
  CbMode.ItemIndex := EnsureRange(FSettings.DupMode, DM_CONTENT, DM_SERIES);
  CbMode.Hint := _('Trùng nội dung: giống từng byte (đọc file).') + LineEnding +
    _('Trùng tên / Tên gần giống / Chuỗi bản sao lưu: chỉ dùng tên, cỡ, ngày từ lần quét – không đọc nội dung, rất nhanh (PRO).');
  CbMode.ShowHint := True;
  CbMode.OnChange := @ModeChange;
  l := MkLbl(Bar1, _('Giống ≥'));
  l.Tag := 5;
  CbSim := TComboBox.Create(Self);
  CbSim.Parent := Bar1;
  CbSim.Style := csDropDownList;
  for i := 0 to High(SIMS) do
    CbSim.Items.Add(IntToStr(SIMS[i]) + '%');
  CbSim.ItemIndex := 3;
  for i := 0 to High(SIMS) do
    if SIMS[i] = FSettings.DupSim then
      CbSim.ItemIndex := i;
  CbSim.Hint := _('Độ giống tên tối thiểu (đã bỏ dấu, hoa thường, ký tự ngăn cách, "Copy", "(1)", "final"…). 100% = chỉ các tên giống hệt sau khi chuẩn hoá.');
  CbSim.ShowHint := True;
  CbSim.OnChange := @OptChange;
  l := MkLbl(Bar1, _('Giữ lại'));
  l.Tag := 6;
  CbPolicy := TComboBox.Create(Self);
  CbPolicy.Parent := Bar1;
  CbPolicy.Style := csDropDown;
  CbPolicy.Items.Add(_('3 bản mới nhất'));
  CbPolicy.Items.Add(_('7 bản mới nhất'));
  CbPolicy.Items.Add(_('14 bản mới nhất'));
  CbPolicy.Items.Add(_('30 bản mới nhất'));
  CbPolicy.Items.Add(_('Bản trong 30 ngày (tối thiểu 3)'));
  CbPolicy.Items.Add(_('Bản trong 90 ngày (tối thiểu 3)'));
  CbPolicy.Items.Add(_('GFS: 7 ngày · 4 tuần · 12 tháng · 2 năm'));
  CbPolicy.Items.Add(_('GFS: 14 ngày · 8 tuần · 24 tháng · 5 năm'));
  CbPolicy.ItemIndex := -1;
  for i := 0 to High(POLICIES) do
    if SameText(FSettings.DupPolicy, POLICIES[i]) then
      CbPolicy.ItemIndex := i;
  if CbPolicy.ItemIndex < 0 then
    CbPolicy.Text := FSettings.DupPolicy;
  CbPolicy.Hint := _('Chính sách giữ lại mỗi chuỗi sao lưu – bản ngoài chính sách là bản có thể dọn.') + LineEnding +
    _('Gõ được chính sách khác: keep:10 (10 bản mới nhất) · age:60,5 (bản trong 60 ngày, tối thiểu 5) · 7d,4w,12m,2y (GFS).') + LineEnding +
    _('Đổi bất cứ lúc nào – không cần tìm lại. Chuột phải một file › Giữ thêm / Bỏ giữ bản này.');
  CbPolicy.ShowHint := True;
  CbPolicy.OnChange := @PolicyChange;
  ChkAcross := TCheckBox.Create(Self);
  ChkAcross.Parent := Bar1;
  ChkAcross.Caption := _('Gộp chuỗi ở nhiều thư mục');
  ChkAcross.Checked := FSettings.DupAcross;
  ChkAcross.Hint := _('Mặc định mỗi thư mục là một chuỗi riêng (VD D:\Backup\SQL và D:\Backup\Web). Bật để gộp cùng tên ở mọi nơi.');
  ChkAcross.ShowHint := True;
  ChkAcross.OnChange := @OptChange;
  l := MkLbl(Bar1, _('Sắp xếp'));
  l.Tag := 7;
  CbSort := TComboBox.Create(Self);
  CbSort.Parent := Bar1;
  CbSort.Style := csDropDownList;
  CbSort.Items.Add(_('Lãng phí nhiều nhất'));
  CbSort.Items.Add(_('Tên A → Z'));
  CbSort.Items.Add(_('Cỡ file lớn nhất'));
  CbSort.Items.Add(_('Mới nhất'));
  CbSort.Items.Add(_('Nhiều bản nhất'));
  CbSort.Items.Add(_('Đường dẫn'));
  CbSort.ItemIndex := EnsureRange(FSettings.DupSort, DSORT_WASTE, DSORT_PATH);
  CbSort.OnChange := @SortChange;

  BtnRun := MkBtn(Bar1, bkPrimary, _('Tìm trùng'), 'scan-search', @RunClick);
  BtnRun.Hint := _('Tìm theo kiểu đã chọn trong kết quả quét hiện tại (chỉ đọc)');
  BtnStop := MkBtn(Bar1, bkLight, _('Dừng'), 'square', @StopClick);
  BtnExport := MkBtn(Bar1, bkLight, _('Xuất báo cáo'), 'file-down', @ExportBtnClick);
  BtnAct := MkBtn(Bar1, bkWarn, _('Xử lý…'), 'triangle-alert', @ActBtnClick);
  BtnAct.Hint := _('Xử lý các bản thừa đang được chọn: cách ly, Thùng rác, hard link, xoá – có cảnh báo trước');

  PopExport := TPopupMenu.Create(Self);
  PopExport.Images := MakeImageList(Self, S(16));
  NewMi(PopExport, _('Báo cáo HTML (in / lưu PDF từ trình duyệt)…'), 'file-text', 0, @ExportHtmlClick);
  NewMi(PopExport, _('Danh sách CSV (Excel) – đủ mọi nhóm…'), 'sheet', 0, @ExportCsvClick);

  PopAct := TPopupMenu.Create(Self);
  PopAct.Images := MakeImageList(Self, S(16));
  NewMi(PopAct, _('Dời vào thư mục cách ly (hoàn tác được)…'), 'archive', DA_QUAR, @ActClick);
  NewMi(PopAct, _('Chuyển vào Thùng rác (ổ trên máy)…'), 'trash-2', DA_RECYCLE, @ActClick);
  NewMi(PopAct, _('Thay bằng hard link (không khuyên dùng)…'), 'link', DA_LINK, @ActClick);
  NewMi(PopAct, _('Xoá vĩnh viễn…'), 'octagon-alert', DA_DELETE, @ActClick);
  PopAct.Items.AddSeparator;
  NewMi(PopAct, _('Hoàn tác một lần cách ly…'), 'undo-2', 0, @UndoClick);
  NewMi(PopAct, _('Mở thư mục nhật ký xử lý'), 'folder-open', 0, @LogDirClick);

  // ---- dòng thông tin ----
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
  Note.BorderSpacing.InnerBorder := S(8);
  Note.Caption := '   ' + _('Mặc định chỉ báo cáo – không đụng tới file. Xử lý bản thừa (Xử lý…) thay đổi dữ liệu: có cảnh báo, kiểm tra lại nội dung trước khi làm và ghi nhật ký. Nên sao lưu trước.');

  // ---- bên phải: theo nhóm dữ liệu, theo loại ----
  Side := TPanel.Create(Self);
  Side.Parent := Self;
  Side.Align := alRight;
  Side.Width := S(330);
  Side.BevelOuter := bvNone;
  Side.Color := clWhite;
  sp := TSplitter.Create(Self);
  sp.Parent := Self;
  sp.Align := alRight;
  sp.Width := S(5);
  LblUnit := MkLbl(Side, _('Theo nhóm dữ liệu'));
  LblUnit.Top := 0;
  LblUnit.Align := alTop;
  LblUnit.BorderSpacing.Around := S(6);
  LvUnit := TListView.Create(Self);
  LvUnit.Parent := Side;
  LvUnit.Top := S(40);
  LvUnit.Align := alTop;
  LvUnit.Height := S(230);
  LvUnit.ViewStyle := vsReport;
  LvUnit.ReadOnly := True;
  LvUnit.RowSelect := True;
  LvUnit.BorderStyle := bsNone;
  AddCol(LvUnit, _('Nhóm dữ liệu'), S(150), False);
  AddCol(LvUnit, _('Bản thừa'), S(64), True);
  AddCol(LvUnit, _('Lãng phí'), S(84), True);
  LblCat := MkLbl(Side, _('Theo loại file'));
  LblCat.Top := S(600);
  LblCat.Align := alTop;
  LblCat.BorderSpacing.Around := S(6);
  LvCat := TListView.Create(Self);
  LvCat.Parent := Side;
  LvCat.Align := alClient;
  LvCat.ViewStyle := vsReport;
  LvCat.ReadOnly := True;
  LvCat.RowSelect := True;
  LvCat.BorderStyle := bsNone;
  AddCol(LvCat, _('Loại'), S(150), False);
  AddCol(LvCat, _('Bản thừa'), S(64), True);
  AddCol(LvCat, _('Lãng phí'), S(84), True);

  // ---- cây nhóm ----
  Tree := TLazVirtualStringTree.Create(Self);
  Tree.Parent := Self;
  Tree.Align := alClient;
  Tree.BorderStyle := bsNone;
  Tree.NodeDataSize := SizeOf(TDupNode);
  Tree.DefaultNodeHeight := S(24);
  Tree.Header.Height := S(28);
  Tree.Header.Options := [hoVisible, hoColumnResize, hoDblClickResize, hoShowHint];
  Tree.Header.Font.Name := UIFontHead;
  Tree.Header.Font.Style := [fsBold];
  Tree.Header.ParentFont := False;
  Tree.Font.Name := UIFontBody;
  Tree.Font.Size := FS(9);
  Tree.TreeOptions.PaintOptions := [toShowButtons, toShowRoot, toThemeAware, toUseBlendedImages, toHotTrack,
    toUseExplorerTheme, toHideFocusRect];
  Tree.TreeOptions.SelectionOptions := [toFullRowSelect, toRightClickSelect];
  Tree.TreeOptions.MiscOptions := [toCheckSupport, toFullRepaintOnResize, toWheelPanning];
  Tree.TreeOptions.AutoOptions := [toAutoScrollOnExpand, toAutoChangeScale];
  Tree.HintMode := hmTooltip;
  Tree.ShowHint := True;
  Tree.Indent := S(18);
  AddTreeCol(_('File / nhóm trùng'), S(280), False);
  AddTreeCol(_('Thư mục'), S(220), False);
  AddTreeCol(_('Dung lượng'), S(90), True);
  AddTreeCol(_('Ngày sửa'), S(120), False);
  AddTreeCol(_('Nhóm dữ liệu'), S(140), False);
  AddTreeCol(_('Trạng thái'), S(170), False);
  Tree.OnInitNode := @TreeInitNode;
  Tree.OnInitChildren := @TreeInitChildren;
  Tree.OnGetText := @TreeGetText;
  Tree.OnBeforeCellPaint := @TreeBeforeCellPaint;
  Tree.OnPaintText := @TreePaintText;
  Tree.OnChecked := @TreeChecked;
  Tree.OnChecking := @TreeChecking;
  Tree.OnDblClick := @TreeDblClick;
  Tree.OnGetHint := @TreeGetHint;
  PopTree := TPopupMenu.Create(Self);
  PopTree.Images := MakeImageList(Self, S(16));
  PopTree.OnPopup := @PopTreePopup;
  NewMi(PopTree, _('Giữ lại bản này (các bản khác là bản thừa)'), 'shield-check', 0, @MiKeep);
  NewMi(PopTree, _('Không phải trùng – ẩn nhóm này (lần sau không hiện)'), 'eye-off', 0, @MiIgnore);
  PopTree.Items.AddSeparator;
  NewMi(PopTree, _('Chọn mọi bản thừa để xử lý'), 'list-checks', 0, @MiMarkAll);
  NewMi(PopTree, _('Bỏ chọn tất cả'), 'square', 0, @MiUnmarkAll);
  PopTree.Items.AddSeparator;
  NewMi(PopTree, _('Mở file'), 'external-link', 0, @MiOpen);
  NewMi(PopTree, _('Mở thư mục chứa'), 'folder-open', 0, @MiReveal);
  mi := NewMi(PopTree, _('Sao chép đường dẫn'), 'copy', 0, @MiCopy);
  mi.ShortCut := ShortCut(VK_C, [ssCtrl]);
  Tree.PopupMenu := PopTree;

  Timer := TTimer.Create(Self);
  Timer.Interval := 250;
  Timer.Enabled := False;
  Timer.OnTimer := @TimerTick;
  KeepChange(nil);
  ModeVisibility;
end;

procedure TDupPanel.LayoutBar(Sender: TObject);
var
  x, y, h, row2, bx: Integer;

  function LblTag(T: Integer): TControl;
  var
    k: Integer;
  begin
    Result := nil;
    for k := 0 to Bar1.ControlCount - 1 do
      if (Bar1.Controls[k] is TLabel) and (Bar1.Controls[k].Tag = T) then
        Exit(Bar1.Controls[k]);
  end;

  { nhãn (theo Tag) + ô – bỏ qua khi ô đang ẩn }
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

  procedure Ctl(C: TControl; W: Integer);
  begin
    if not C.Visible then
      Exit;
    C.SetBounds(x, y, W, h);
    x := x + W + S(8);
  end;

begin
  if not Bar1.HandleAllocated then
    Exit;   // chưa gắn vào cửa sổ – bố cục khi hiện
  h := S(28);
  // hàng 1: kiểu tìm + điều kiện · nút bên phải
  y := S(8);
  x := S(10);
  Pair(4, CbMode, S(250));
  Pair(5, CbSim, S(70));
  Pair(1, CbMin, S(90));
  Pair(2, CbCat, S(150));
  bx := Bar1.Width - S(10) - BtnAct.Width;
  BtnAct.SetBounds(bx, y - S(1), BtnAct.Width, S(30));
  bx := bx - S(8) - BtnExport.Width;
  BtnExport.SetBounds(bx, y - S(1), BtnExport.Width, S(30));
  bx := Max(x, bx - S(8) - BtnRun.Width - BtnStop.Width - S(8));
  BtnRun.SetBounds(bx, y - S(1), BtnRun.Width, S(30));
  BtnStop.SetBounds(bx + BtnRun.Width + S(8), y - S(1), BtnStop.Width, S(30));
  // hàng 2: giữ lại (quy tắc / chính sách) · sắp xếp
  row2 := y + h + S(8);
  y := row2;
  x := S(10);
  Pair(3, CbKeep, S(190));
  Ctl(EdPrefer, S(160));
  Ctl(BtnPrefer, S(30));
  Pair(6, CbPolicy, S(260));
  if ChkAcross.Visible then
    Ctl(ChkAcross, Bar1.Canvas.TextWidth(ChkAcross.Caption) + S(30));
  Pair(7, CbSort, S(170));
end;

procedure TDupPanel.LayoutInfo(Sender: TObject);
begin
  if Prog.Visible then
  begin
    Prog.SetBounds(InfoBar.Width - S(230), (InfoBar.Height - S(14)) div 2, S(220), S(14));
    LblInfo.SetBounds(S(12), 0, InfoBar.Width - S(250), InfoBar.Height);
  end
  else
    LblInfo.SetBounds(S(12), 0, InfoBar.Width - S(24), InfoBar.Height);
end;

function TDupPanel.ReadOptions: TDupOptions;
begin
  Result := Default(TDupOptions);
  Result.MinSize := ParseSizeText(CbMin.Text, 500 * 1024);
  if CbCat.ItemIndex > 0 then
    Result.Cats := DUP_CATS[CbCat.ItemIndex - 1].Key;
  Result.Keep := Max(0, CbKeep.ItemIndex);
  Result.PreferDir := Trim(EdPrefer.Text);
  Result.UseCache := FSettings.DupCache;
  Result.Mode := CurMode;
  Result.MinSim := SIMS[Max(0, CbSim.ItemIndex)];
  Result.Series := CurPolicy;
  Result.SeriesAcrossDirs := ChkAcross.Checked;
end;

function TDupPanel.CurMode: Integer;
begin
  Result := EnsureRange(CbMode.ItemIndex, DM_CONTENT, DM_SERIES);
end;

function TDupPanel.CurPolicy: TSeriesPolicy;
var
  t: string;
begin
  Result := DefaultSeriesPolicy;
  if (CbPolicy.ItemIndex >= 0) and (CbPolicy.ItemIndex <= High(POLICIES)) and (CbPolicy.Text = CbPolicy.Items[CbPolicy.ItemIndex]) then
    t := POLICIES[CbPolicy.ItemIndex]
  else
    t := Trim(CbPolicy.Text);
  if not ParseSeriesPolicy(t, Result) then
    Result := DefaultSeriesPolicy;
end;

procedure TDupPanel.ModeVisibility;
var
  m: Integer;
begin
  m := CurMode;
  CbSim.Visible := m = DM_SIMILAR;
  CbPolicy.Visible := m = DM_SERIES;
  ChkAcross.Visible := m = DM_SERIES;
  CbKeep.Visible := m <> DM_SERIES;
  EdPrefer.Visible := CbKeep.Visible and (CbKeep.ItemIndex = KEEP_PREFER);
  BtnPrefer.Visible := EdPrefer.Visible;
  LayoutBar(nil);
  UpdateInfo;
end;

procedure TDupPanel.ModeChange(Sender: TObject);
begin
  if (CurMode <> DM_CONTENT) and not ProAllowed(pfDupName) then
  begin
    CbMode.ItemIndex := DM_CONTENT;
    ProLockedDlg(pfDupName);
  end;
  // tìm theo tên: mặc định xét mọi cỡ (500 KB là mặc định của trùng nội dung)
  if (CurMode <> DM_CONTENT) and (ParseSizeText(CbMin.Text, 0) = 500 * 1024) then
    CbMin.Text := '0 B'
  else if (CurMode = DM_CONTENT) and (ParseSizeText(CbMin.Text, 0) = 0) then
    CbMin.Text := '500 KB';
  FSettings.DupMode := CurMode;
  OptChange(nil);
  ModeVisibility;
end;

procedure TDupPanel.PolicyChange(Sender: TObject);
var
  i: Integer;
begin
  i := CbPolicy.ItemIndex;
  if (i >= 0) and (i <= High(POLICIES)) and (CbPolicy.Text = CbPolicy.Items[i]) then
    FSettings.DupPolicy := POLICIES[i]
  else
    FSettings.DupPolicy := Trim(CbPolicy.Text);
  if (FR <> nil) and not Busy and (FR.Opt.Mode = DM_SERIES) then
  begin
    FR.Opt.Series := CurPolicy;
    ApplySeriesPolicy(FR, FR.Opt.Series, Now);
    ShowResult;
  end;
end;

procedure TDupPanel.SortChange(Sender: TObject);
begin
  FSettings.DupSort := Max(0, CbSort.ItemIndex);
  if (FR <> nil) and not Busy then
  begin
    FR.SortGroups(FSettings.DupSort);
    ShowResult;
  end;
end;

procedure TDupPanel.MiIgnore(Sender: TObject);
var
  d: PDupNode;
  g, i: Integer;
begin
  if (FR = nil) or (Tree.FocusedNode = nil) then
    Exit;
  d := Tree.GetNodeData(Tree.FocusedNode);
  g := d^.G;
  if (g < 0) or (g > High(FR.Groups)) then
    Exit;
  DupIgnoreAdd(DupIgnoreKey(FR.Groups[g]));
  for i := g to High(FR.Groups) - 1 do
    FR.Groups[i] := FR.Groups[i + 1];
  SetLength(FR.Groups, Length(FR.Groups) - 1);
  Inc(FR.Ignored);
  ShowResult;
end;

procedure TDupPanel.OptChange(Sender: TObject);
var
  o: TDupOptions;
begin
  o := ReadOptions;
  FSettings.DupMinSize := o.MinSize;
  FSettings.DupCat := o.Cats;
  FSettings.DupSim := o.MinSim;
  FSettings.DupAcross := o.SeriesAcrossDirs;
end;

procedure TDupPanel.KeepChange(Sender: TObject);
var
  v: Boolean;
begin
  v := (CbKeep.ItemIndex = KEEP_PREFER) and ((CbMode = nil) or (CurMode <> DM_SERIES));
  if EdPrefer.Visible <> v then
  begin
    EdPrefer.Visible := v;
    BtnPrefer.Visible := v;
    LayoutBar(nil);
  end;
  FSettings.DupKeep := Max(0, CbKeep.ItemIndex);
  FSettings.DupPreferDir := Trim(EdPrefer.Text);
  if (Sender <> nil) and (FR <> nil) and not Busy then
  begin
    FR.Opt.Keep := FSettings.DupKeep;
    FR.Opt.PreferDir := FSettings.DupPreferDir;
    FR.ApplyKeep(FR.Opt.Keep, FR.Opt.PreferDir);
    ShowResult;
  end;
end;

procedure TDupPanel.PreferClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
  r: TDirNode;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Thư mục ưu tiên giữ');
    r := nil;
    if Assigned(FGetRoot) then
      r := FGetRoot();
    if EdPrefer.Text <> '' then
      d.InitialDir := EdPrefer.Text
    else if r <> nil then
      d.InitialDir := r.FullPath;
    if d.Execute then
      EdPrefer.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TDupPanel.Run;
begin
  RunClick(nil);
end;

procedure TDupPanel.RunClick(Sender: TObject);
var
  root: TDirNode;
  units: TUnitRowArray;
  o: TDupOptions;
begin
  if Busy then
    Exit;
  root := nil;
  if Assigned(FGetRoot) then
    root := FGetRoot();
  if root = nil then
  begin
    LblInfo.Caption := _('Hãy quét một ổ đĩa / thư mục trước (nút Quét ở trên), rồi bấm Tìm trùng.');
    Exit;
  end;
  o := ReadOptions;
  if (o.Mode <> DM_CONTENT) and not ProAllowed(pfDupName) then
  begin
    ProLockedDlg(pfDupName);
    Exit;
  end;
  OptChange(nil);
  FSettings.DupMode := o.Mode;
  FSettings.Save;
  units := nil;
  FreeAndNil(FOld);
  if Assigned(FGetUnits) then
    units := FGetUnits();
  Tree.Clear;
  FreeAndNil(FR);
  LvUnit.Items.Clear;
  LvCat.Items.Clear;
  FThread := TDupThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.R := TDupResult.Create;
  FThread.Cands := DupCollect(root, o, units, FThread.R);
  FThread.OnTerminate := @ThreadDone;
  Prog.Position := 0;
  Prog.Visible := True;
  LayoutInfo(nil);
  if o.Mode = DM_CONTENT then
    LblInfo.Caption := Format(_('Đang so kích thước %s file…'), [FmtInt(Length(FThread.Cands))])
  else
    LblInfo.Caption := Format(_('Đang so tên %s file…'), [FmtInt(Length(FThread.Cands))]);
  UpdateButtons;
  Timer.Enabled := True;
  FThread.Start;
end;

procedure TDupPanel.StopClick(Sender: TObject);
begin
  if FThread <> nil then
    FThread.Cancel := True;
  FActCancel := True;
end;

procedure TDupPanel.TimerTick(Sender: TObject);
var
  t: TDupThread;
begin
  t := FThread;
  if t = nil then
    Exit;
  if t.R.Opt.Mode <> DM_CONTENT then
    Exit;
  case t.Stage of
    2:
      begin
        LblInfo.Caption := Format(_('Bước 2/3 – đọc phần đầu, giữa, cuối: %s / %s file cùng cỡ · đã đọc %s'),
          [FmtInt(t.PDone), FmtInt(t.PTotal), FmtSize(t.PBytes)]);
        if t.PTotal > 0 then
          Prog.Position := Round(t.PDone * 500 / t.PTotal);
      end;
    3:
      begin
        LblInfo.Caption := Format(_('Bước 3/3 – so toàn bộ nội dung: %s / %s · đã đọc %s'),
          [FmtSize(t.PDone), FmtSize(t.PTotal), FmtSize(t.PBytes)]);
        if t.PTotal > 0 then
          Prog.Position := 500 + Round(t.PDone * 500 / t.PTotal);
      end;
  else
    LblInfo.Caption := Format(_('Bước 1/3 – so kích thước: %s file cùng cỡ với file khác'), [FmtInt(t.PTotal)]);
  end;
end;

procedure TDupPanel.ThreadDone(Sender: TObject);
begin
  Timer.Enabled := False;
  Prog.Visible := False;
  LayoutInfo(nil);
  if FThread = nil then
    Exit;
  FR := FThread.R;
  FThread.R := nil;
  FThread.Cands := nil;
  // không giải phóng luồng trong OnTerminate – để lần sau
  FreeAndNil(FOld);
  FOld := FThread;
  FThread := nil;
  if FSettings.DupSort <> DSORT_WASTE then
    FR.SortGroups(FSettings.DupSort);
  ShowResult;
end;

procedure TDupPanel.ShowResult;
begin
  Tree.BeginUpdate;
  try
    Tree.Clear;
    if FR <> nil then
      Tree.RootNodeCount := Length(FR.Groups);
  finally
    Tree.EndUpdate;
  end;
  FillStats;
  UpdateInfo;
  UpdateButtons;
end;

procedure TDupPanel.FillStats;
var
  st: TDupStatArray;
  i: Integer;

  procedure Fill(LV: TListView; const A: TDupStatArray);
  var
    k: Integer;
    it: TListItem;
  begin
    LV.Items.BeginUpdate;
    try
      LV.Items.Clear;
      for k := 0 to High(A) do
      begin
        it := LV.Items.Add;
        it.Caption := A[k].Name;
        it.SubItems.Add(FmtInt(A[k].Files));
        it.SubItems.Add(FmtSize(A[k].Wasted));
      end;
    finally
      LV.Items.EndUpdate;
    end;
  end;

begin
  if FR = nil then
    Exit;
  if Length(FR.Units) > 0 then
  begin
    st := FR.ByUnit;
    Fill(LvUnit, st);
    i := 0;
    LblUnit.Caption := _('Theo nhóm dữ liệu');
  end
  else
  begin
    LvUnit.Items.Clear;
    LblUnit.Caption := _('Theo nhóm dữ liệu (chưa đặt – xem thẻ Nhóm dữ liệu)');
  end;
  Fill(LvCat, FR.ByCat);
end;

procedure TDupPanel.UpdateInfo;
var
  s: string;
  n, k: Integer;
  b: Int64;
begin
  if FThread <> nil then
    Exit;
  if FR = nil then
  begin
    case CurMode of
      DM_NAME: LblInfo.Caption := _('Tìm file CÙNG TÊN ở các thư mục khác nhau (không phân biệt hoa thường, dấu tiếng Việt) – không đọc nội dung. Bấm Tìm trùng.');
      DM_SIMILAR: LblInfo.Caption := _('Tìm file TÊN GẦN GIỐNG: bỏ dấu, ký tự ngăn cách và đuôi kiểu bản sao ("Copy", "(1)", "final", "_v2"…), so độ giống tên – không đọc nội dung. Bấm Tìm trùng.');
      DM_SERIES: LblInfo.Caption := _('Tìm CHUỖI BẢN SAO LƯU / PHIÊN BẢN (cùng gốc tên, khác ngày / số phiên bản), giữ lại theo chính sách và kiểm tra sức khoẻ sao lưu. Bấm Tìm trùng.');
    else
      LblInfo.Caption := _('Tìm file TRÙNG NỘI DUNG (giống từng byte, không xét tên) trong kết quả quét: so kích thước → phần đầu/giữa/cuối → toàn bộ (xxHash64). Bấm Tìm trùng.');
    end;
    Exit;
  end;
  if FR.Opt.Mode = DM_SERIES then
  begin
    n := 0;
    for k := 0 to High(FR.Groups) do
      if FR.Groups[k].Health <> '' then
        Inc(n);
    s := Format(_('%s chuỗi · %s bản ngoài chính sách (%s) · giải phóng được %s · %s chuỗi cần chú ý'),
      [FmtInt(Length(FR.Groups)), FmtInt(FR.ExtraFiles), SeriesPolicyText(FR.Opt.Series), FmtSize(FR.Wasted), FmtInt(n)]);
  end
  else if Length(FR.Groups) = 0 then
    s := Format(_('Không có file trùng · đã xét %s file ≥ %s'), [FmtInt(FR.Considered), FmtSize(FR.Opt.MinSize)])
  else
    s := Format(_('%s nhóm · %s bản thừa · lãng phí %s (%s thư mục) · đã xét %s file ≥ %s'),
      [FmtInt(Length(FR.Groups)), FmtInt(FR.ExtraFiles), FmtSize(FR.Wasted),
      FmtPct(IfThen(FR.RootSize > 0, FR.Wasted * 100.0 / Max(1, FR.RootSize), 0)), FmtInt(FR.Considered),
      FmtSize(FR.Opt.MinSize)]) + IfThen(CostEnabled, ' · ' + _('tốn ') + CostText(FR.Wasted), '');
  s := s + ' · ' + FmtDuration(FR.ElapsedMs);
  if FR.Ignored > 0 then
    s := s + ' · ' + Format(_('ẩn %s nhóm "Không phải trùng"'), [FmtInt(FR.Ignored)]);
  if FR.SkipCloud > 0 then
    s := s + ' · ' + Format(_('bỏ qua %s file chỉ trên mây'), [FmtInt(FR.SkipCloud)]);
  if FR.HardLinks > 0 then
    s := s + ' · ' + Format(_('%s hard link'), [FmtInt(FR.HardLinks)]);
  if FR.ReadErrors > 0 then
    s := s + ' · ' + Format(_('%s file không đọc được'), [FmtInt(FR.ReadErrors)]);
  if FR.Partial then
    s := s + ' · ' + _('ĐÃ DỪNG GIỮA CHỪNG');
  n := DupCountMarked(FR, b);
  if n > 0 then
    s := s + ' · ' + Format(_('đang chọn %s bản thừa (%s)'), [FmtInt(n), FmtSize(b)]);
  LblInfo.Caption := s;
end;

procedure TDupPanel.UpdateButtons;
var
  has: Boolean;
begin
  has := (FR <> nil) and (Length(FR.Groups) > 0);
  BtnRun.Enabled := not Busy;
  BtnStop.Enabled := Busy;
  BtnExport.Enabled := (FR <> nil) and not Busy;
  BtnAct.Enabled := not Busy;   // vẫn mở được để Hoàn tác cách ly
  CbMin.Enabled := not Busy;
  CbCat.Enabled := not Busy;
  CbMode.Enabled := not Busy;
end;

{ ---------- cây ---------- }

function TDupPanel.RelDir(const Path: string): string;
var
  r: string;
begin
  Result := ExtractFileDir(Path);
  if FR = nil then
    Exit;
  r := ExcludeTrailingPathDelimiter(FR.Root);
  if SameText(Copy(Result, 1, Length(r)), r) then
  begin
    Result := Copy(Result, Length(r) + 1, MaxInt);
    if Result = '' then
      Result := '.'
    else if Result[1] in ['\', '/'] then
      Delete(Result, 1, 1);
  end;
end;

procedure TDupPanel.TreeInitNode(Sender: TBaseVirtualTree; ParentNode, Node: PVirtualNode;
  var InitialStates: TVirtualNodeInitStates);
var
  d: PDupNode;
begin
  d := Sender.GetNodeData(Node);
  if ParentNode = nil then
  begin
    d^.G := Node^.Index;
    d^.F := -1;
    Include(InitialStates, ivsHasChildren);
    if Node^.Index < 30 then
      Include(InitialStates, ivsExpanded);
  end
  else
  begin
    d^.G := PDupNode(Sender.GetNodeData(ParentNode))^.G;
    d^.F := Node^.Index;
    with FR.Groups[d^.G].Files[d^.F] do
      if Keep or (Status <> DS_NONE) then
        Node^.CheckType := ctNone
      else
      begin
        Node^.CheckType := ctCheckBox;
        if Mark then
          Node^.CheckState := csCheckedNormal
        else
          Node^.CheckState := csUncheckedNormal;
      end;
  end;
end;

procedure TDupPanel.TreeInitChildren(Sender: TBaseVirtualTree; Node: PVirtualNode; var ChildCount: Cardinal);
var
  d: PDupNode;
begin
  d := Sender.GetNodeData(Node);
  if (FR <> nil) and (d^.F < 0) then
    ChildCount := Length(FR.Groups[d^.G].Files)
  else
    ChildCount := 0;
end;

procedure TDupPanel.TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  TextType: TVSTTextType; var CellText: String);
var
  d: PDupNode;
  g: ^TDupGroup;
begin
  CellText := '';
  if FR = nil then
    Exit;
  d := Sender.GetNodeData(Node);
  if (d^.G < 0) or (d^.G > High(FR.Groups)) then
    Exit;
  g := @FR.Groups[d^.G];
  if d^.F < 0 then
    case Column of
      0: if g^.Kind = DM_CONTENT then
           CellText := Format(_('%d bản – %s'), [Length(g^.Files), ExtractFileName(g^.Files[0].Path)])
         else
           CellText := Format(_('%d bản – %s'), [Length(g^.Files), g^.Key]);
      1: CellText := IfThen(g^.Kind <> DM_CONTENT, GroupReason(g^) + ' · ') + g^.Cat +
           IfThen(g^.CrossUnit, ' · ' + _('nhiều nhóm dữ liệu')) + IfThen(g^.Reparse, ' · ' + _('có file reparse'));
      2: if g^.Kind = DM_CONTENT then
           CellText := FmtSize(g^.Size);
      3: if g^.Kind = DM_SERIES then
           CellText := _('mới nhất ') + FmtDate(GroupNewest(g^));
      5: if g^.Health <> '' then
           CellText := '⚠ ' + g^.Health
         else if g^.Kind = DM_SERIES then
           CellText := _('giải phóng được ') + FmtSize(FR.GroupWasted(d^.G))
         else
           CellText := _('lãng phí ') + FmtSize(FR.GroupWasted(d^.G));
    end
  else
    with g^.Files[d^.F] do
      case Column of
        0: CellText := ExtractFileName(Path);
        1: CellText := RelDir(Path);
        2: CellText := FmtSize(Size);
        3: if StampFromName then
             CellText := FmtDate(Stamp) + _(' (trong tên)')
           else
             CellText := FmtDate(MTime);
        4: if (UnitIdx >= 0) and (UnitIdx < Length(FR.Units)) then
             CellText := FR.Units[UnitIdx];
        5: if Keep then
             CellText := _('Giữ lại')
           else if Status = DS_ERROR then
             CellText := _('Bỏ qua: ') + Note
           else if Status <> DS_NONE then
             CellText := DupStatusText(Status)
           else if Mark then
             CellText := FileRole(g^, g^.Files[d^.F]) + _(' – sẽ xử lý')
           else
             CellText := FileRole(g^, g^.Files[d^.F]) + _(' – không xử lý');
      end;
end;

procedure TDupPanel.TreeBeforeCellPaint(Sender: TBaseVirtualTree; TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; CellPaintMode: TVTCellPaintMode; CellRect: TRect; var ContentRect: TRect);
var
  d: PDupNode;
begin
  if FR = nil then
    Exit;
  d := Sender.GetNodeData(Node);
  if d^.F < 0 then
    TargetCanvas.Brush.Color := HexToColor('#F1F5F9')
  else if FR.Groups[d^.G].Files[d^.F].Keep then
    TargetCanvas.Brush.Color := HexToColor('#ECFDF5')
  else
    Exit;
  TargetCanvas.FillRect(CellRect);
end;

procedure TDupPanel.TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; TextType: TVSTTextType);
var
  d: PDupNode;
begin
  if FR = nil then
    Exit;
  d := Sender.GetNodeData(Node);
  if d^.F < 0 then
  begin
    TargetCanvas.Font.Style := [fsBold];
    if Column = 5 then
    begin
      if FR.Groups[d^.G].Health <> '' then
        TargetCanvas.Font.Color := ClrDanger
      else
        TargetCanvas.Font.Color := HexToColor('#B45309');
    end;
  end
  else
    with FR.Groups[d^.G].Files[d^.F] do
      if Keep then
      begin
        if Column in [0, 5] then
        begin
          TargetCanvas.Font.Style := [fsBold];
          TargetCanvas.Font.Color := HexToColor('#047857');
        end;
      end
      else if Status = DS_ERROR then
      begin
        if Column = 5 then
          TargetCanvas.Font.Color := ClrDanger;
      end
      else if Status <> DS_NONE then
        TargetCanvas.Font.Color := ClrMuted;
end;

procedure TDupPanel.TreeChecking(Sender: TBaseVirtualTree; Node: PVirtualNode; var NewState: TCheckState;
  var Allowed: Boolean);
var
  d: PDupNode;
begin
  d := Sender.GetNodeData(Node);
  Allowed := (FR <> nil) and not FActing and (d^.F >= 0) and not FR.Groups[d^.G].Files[d^.F].Keep and
    (FR.Groups[d^.G].Files[d^.F].Status = DS_NONE);
end;

procedure TDupPanel.TreeChecked(Sender: TBaseVirtualTree; Node: PVirtualNode);
var
  d: PDupNode;
begin
  d := Sender.GetNodeData(Node);
  if (FR = nil) or (d^.F < 0) then
    Exit;
  FR.Groups[d^.G].Files[d^.F].Mark := Node^.CheckState = csCheckedNormal;
  Sender.InvalidateNode(Node);
  UpdateInfo;
end;

function TDupPanel.FileOf(Node: PVirtualNode): Integer;
var
  d: PDupNode;
begin
  Result := -1;
  if (Node = nil) or (FR = nil) then
    Exit;
  d := Tree.GetNodeData(Node);
  Result := d^.F;
end;

procedure TDupPanel.TreeDblClick(Sender: TObject);
begin
  if FileOf(Tree.FocusedNode) >= 0 then
    MiReveal(nil);
end;

procedure TDupPanel.TreeGetHint(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  var LineBreakStyle: TVTTooltipLineBreakStyle; var HintText: String);
var
  d: PDupNode;
begin
  HintText := '';
  if FR = nil then
    Exit;
  d := Sender.GetNodeData(Node);
  if d^.F >= 0 then
    with FR.Groups[d^.G].Files[d^.F] do
      HintText := Path + IfThen(Note <> '', LineEnding + Note)
  else
  begin
    HintText := GroupReason(FR.Groups[d^.G]);
    if FR.Groups[d^.G].Health <> '' then
      HintText := HintText + LineEnding + '⚠ ' + FR.Groups[d^.G].Health;
  end;
end;

procedure TDupPanel.PopTreePopup(Sender: TObject);
var
  f: Integer;
  i: Integer;
begin
  f := FileOf(Tree.FocusedNode);
  for i := 0 to PopTree.Items.Count - 1 do
    if PopTree.Items[i].Caption <> '-' then
      PopTree.Items[i].Enabled := (FR <> nil) and not FActing;
  if (f < 0) and (PopTree.Items.Count > 0) then
  begin
    PopTree.Items[0].Enabled := False;
    PopTree.Items[6].Enabled := False;
    PopTree.Items[7].Enabled := False;
    PopTree.Items[8].Enabled := False;
  end;
  // chuỗi sao lưu: nhiều bản giữ lại – bấm để giữ thêm / bỏ giữ
  if (FR <> nil) and (FR.Opt.Mode = DM_SERIES) then
    PopTree.Items[0].Caption := _('Giữ thêm / bỏ giữ bản này')
  else
    PopTree.Items[0].Caption := _('Giữ lại bản này (các bản khác là bản thừa)');
end;

procedure TDupPanel.MiKeep(Sender: TObject);
var
  d: PDupNode;
  n: PVirtualNode;
begin
  n := Tree.FocusedNode;
  if FileOf(n) < 0 then
    Exit;
  d := Tree.GetNodeData(n);
  if FR.Groups[d^.G].Files[d^.F].Status <> DS_NONE then
    Exit;
  if FR.Groups[d^.G].Kind = DM_SERIES then
    with FR.Groups[d^.G].Files[d^.F] do
    begin
      Keep := not Keep;
      Mark := False;
    end
  else
    FR.SetKeep(d^.G, d^.F);
  // dựng lại nhóm
  n := Tree.NodeParent[n];
  Tree.ReinitChildren(n, True);
  Tree.InvalidateChildren(n, True);
  FillStats;
  UpdateInfo;
end;

procedure TDupPanel.MiMarkAll(Sender: TObject);
var
  g, i: Integer;
begin
  if FR = nil then
    Exit;
  for g := 0 to High(FR.Groups) do
    for i := 0 to High(FR.Groups[g].Files) do
      with FR.Groups[g].Files[i] do
        Mark := not Keep and (Status = DS_NONE);
  ShowResult;
end;

procedure TDupPanel.MiUnmarkAll(Sender: TObject);
var
  g, i: Integer;
begin
  if FR = nil then
    Exit;
  for g := 0 to High(FR.Groups) do
    for i := 0 to High(FR.Groups[g].Files) do
      FR.Groups[g].Files[i].Mark := False;
  ShowResult;
end;

procedure TDupPanel.MiOpen(Sender: TObject);
var
  d: PDupNode;
begin
  if FileOf(Tree.FocusedNode) < 0 then
    Exit;
  d := Tree.GetNodeData(Tree.FocusedNode);
  ShellOpen(FR.Groups[d^.G].Files[d^.F].Path);
end;

procedure TDupPanel.MiReveal(Sender: TObject);
var
  d: PDupNode;
begin
  if FileOf(Tree.FocusedNode) < 0 then
    Exit;
  d := Tree.GetNodeData(Tree.FocusedNode);
  RevealInExplorer(FR.Groups[d^.G].Files[d^.F].Path);
end;

procedure TDupPanel.MiCopy(Sender: TObject);
var
  d: PDupNode;
  n: PVirtualNode;
  s: string;
  i: Integer;
begin
  n := Tree.FocusedNode;
  if (n = nil) or (FR = nil) then
    Exit;
  d := Tree.GetNodeData(n);
  if d^.F >= 0 then
    s := FR.Groups[d^.G].Files[d^.F].Path
  else
  begin
    s := '';
    for i := 0 to High(FR.Groups[d^.G].Files) do
      s := s + FR.Groups[d^.G].Files[i].Path + LineEnding;
  end;
  Clipboard.AsText := s;
end;

{ ---------- xuất ---------- }

procedure TDupPanel.ExportBtnClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnExport.ClientToScreen(Point(0, BtnExport.Height));
  PopExport.PopUp(p.X, p.Y);
end;

function DefName(R: TDupResult; const Ext: string): string;
var
  n: string;
begin
  n := ExtractFileName(ExcludeTrailingPathDelimiter(R.Root));
  if (n = '') or (Pos(':', n) > 0) then
    n := StringReplace(StringReplace(R.Root, ':', '', [rfReplaceAll]), '\', '', [rfReplaceAll]);
  Result := SafeFileName(_('TrungLap') + '_' + n + '_' + FormatDateTime('yyyymmdd-hhnn', R.When)) + Ext;
end;

procedure TDupPanel.ExportHtmlClick(Sender: TObject);
var
  d: TSaveDialog;
begin
  if FR = nil then
    Exit;
  d := TSaveDialog.Create(Self);
  try
    d.Title := _('Xuất báo cáo file trùng lặp');
    d.Filter := _('Trang HTML|*.html');
    d.DefaultExt := 'html';
    d.InitialDir := FSettings.ExportDir;
    d.FileName := DefName(FR, '.html');
    d.Options := d.Options + [ofOverwritePrompt];
    if not d.Execute then
      Exit;
    WriteDupHtml(FR, d.FileName);
    FSettings.ExportDir := ExtractFileDir(d.FileName);
    FSettings.Save;
    if FSettings.OpenAfter then
      ShellOpen(d.FileName);
    LblInfo.Caption := _('Đã xuất: ') + d.FileName;
  finally
    d.Free;
  end;
end;

procedure TDupPanel.ExportCsvClick(Sender: TObject);
var
  d: TSaveDialog;
begin
  if FR = nil then
    Exit;
  d := TSaveDialog.Create(Self);
  try
    d.Title := _('Xuất danh sách file trùng lặp');
    d.Filter := _('CSV (Excel)|*.csv');
    d.DefaultExt := 'csv';
    d.InitialDir := FSettings.ExportDir;
    d.FileName := DefName(FR, '.csv');
    d.Options := d.Options + [ofOverwritePrompt];
    if not d.Execute then
      Exit;
    WriteDupCsv(FR, d.FileName);
    FSettings.ExportDir := ExtractFileDir(d.FileName);
    FSettings.Save;
    if FSettings.OpenAfter then
      ShellOpen(d.FileName);
    LblInfo.Caption := _('Đã xuất: ') + d.FileName;
  finally
    d.Free;
  end;
end;

{ ---------- xử lý ---------- }

procedure TDupPanel.ActBtnClick(Sender: TObject);
var
  p: TPoint;
  i, n: Integer;
  b: Int64;
begin
  n := DupCountMarked(FR, b);
  for i := 0 to PopAct.Items.Count - 1 do
    if PopAct.Items[i].Tag >= DA_QUAR then
      PopAct.Items[i].Enabled := (n > 0) and ((FR = nil) or (FR.Opt.Mode = DM_CONTENT) or
        (PopAct.Items[i].Tag in [DA_QUAR, DA_RECYCLE]));
  p := BtnAct.ClientToScreen(Point(0, BtnAct.Height));
  PopAct.PopUp(p.X, p.Y);
end;

procedure TDupPanel.ActProgress(Done, Total: Integer; const Path: string);
begin
  LblInfo.Caption := Format(_('Đang xử lý %d / %d: %s'), [Done, Total, Path]);
  if Total > 0 then
    Prog.Position := Round(Done * 1000 / Total);
  Application.ProcessMessages;
end;

procedure TDupPanel.ActClick(Sender: TObject);
var
  act, n: Integer;
  b: Int64;
  quar: string;
  st: TDupActStats;
  msg: string;
begin
  if (FR = nil) or Busy then
    Exit;
  act := TMenuItem(Sender).Tag;
  n := DupCountMarked(FR, b);
  if n = 0 then
    Exit;
  quar := FSettings.DupQuarDir;
  if quar = '' then
    quar := DupDefaultQuarDir(FR.Root);
  if not ConfirmDupAction(Self, act, n, b, quar, FR.Root) then
    Exit;
  if act = DA_QUAR then
  begin
    FSettings.DupQuarDir := quar;
    FSettings.Save;
  end;
  FActing := True;
  FActCancel := False;
  UpdateButtons;
  Prog.Position := 0;
  Prog.Visible := True;
  LayoutInfo(nil);
  try
    st := RunDupAction(FR, act, quar, GetParentForm(Self).Handle, @ActProgress, @FActCancel);
  finally
    FActing := False;
    Prog.Visible := False;
    LayoutInfo(nil);
  end;
  if FPendingReset then
  begin
    Reset;   // mô hình đã đổi trong lúc xử lý → bỏ kết quả cũ
    if Assigned(FOnModel) then
      FOnModel(Self);
    Exit;
  end;
  ShowResult;
  if Assigned(FOnModel) then
    FOnModel(Self);
  msg := Format(_('%s: xong %d file (%s), bỏ qua %d.'), [DupActionName(act), st.Done, FmtSize(st.Freed), st.Skipped]);
  if (act = DA_QUAR) and (st.Done > 0) then
    msg := msg + LineEnding + LineEnding + _('Thư mục cách ly: ') + st.QuarDir + LineEnding +
      _('Hoàn tác: Xử lý… › Hoàn tác một lần cách ly – chọn file ') + QUAR_LOG + _(' trong thư mục trên.');
  if act = DA_LINK then
    msg := msg + LineEnding + LineEnding + _('Dung lượng trên cây chưa đổi (đường dẫn vẫn còn) – ổ đĩa đã được giải phóng.');
  if st.Skipped > 0 then
    msg := msg + LineEnding + LineEnding + _('Lý do bỏ qua xem ở cột Trạng thái.');
  if st.LogFile <> '' then
    msg := msg + LineEnding + LineEnding + _('Nhật ký: ') + st.LogFile;
  MessageDlg(AppName, msg, mtInformation, [mbOK], 0);
  LblInfo.Caption := StringReplace(msg, LineEnding, ' ', [rfReplaceAll]);
end;

procedure TDupPanel.UndoClick(Sender: TObject);
var
  d: TOpenDialog;
  errs: TStringList;
  n: Integer;
  s: string;
begin
  d := TOpenDialog.Create(Self);
  errs := TStringList.Create;
  try
    d.Title := _('Chọn nhật ký cách ly để hoàn tác');
    d.Filter := QUAR_LOG + '|' + QUAR_LOG + '|CSV|*.csv';
    if FSettings.DupQuarDir <> '' then
      d.InitialDir := FSettings.DupQuarDir;
    if not d.Execute then
      Exit;
    if MessageDlg(AppName, _('Đưa các file trong lần cách ly này về lại vị trí cũ?') + LineEnding +
      _('File nào ở vị trí cũ đã có file khác sẽ được giữ nguyên (không ghi đè).'), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;
    if not UndoQuarantine(d.FileName, errs, n) then
    begin
      MessageDlg(AppName, _('Không đọc được nhật ký cách ly.'), mtError, [mbOK], 0);
      Exit;
    end;
    s := Format(_('Đã đưa về vị trí cũ %d file.'), [n]);
    if errs.Count > 0 then
      s := s + LineEnding + LineEnding + Format(_('%d file không hoàn tác được:'), [errs.Count]) + LineEnding +
        Copy(errs.Text, 1, 1500);
    s := s + LineEnding + LineEnding + _('Bấm Quét lại (F5) để cập nhật cây dung lượng.');
    MessageDlg(AppName, s, mtInformation, [mbOK], 0);
  finally
    errs.Free;
    d.Free;
  end;
end;

procedure TDupPanel.LogDirClick(Sender: TObject);
begin
  ForceDirectories(DupLogDir);
  ShellOpen(DupLogDir);
end;

end.
