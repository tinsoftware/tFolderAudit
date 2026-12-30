(* tFolderAudit – Giai đoạn 5 (CHỈ ĐỌC):
  • thẻ "Bảo mật": dấu hiệu mã độc tống tiền, EFS, thư mục ngụy trang CLSID, luồng dữ liệu phụ (ADS), chủ sở hữu,
    file ẩn, đường dẫn dài, tên lỗi, liên kết, nén, file trên mây – kiểm tra nhanh tự chạy, kiểm tra sâu chạy nền.
  • thẻ "Ổ đĩa & chia sẻ": BitLocker, Shadow Copy, hạn mức NTFS / FSRM, chia sẻ SMB & quyền hiệu lực (chia sẻ × NTFS). *)
unit tfa_secpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms, Types, Menus, LCLType, Clipbrd,
  laz.VirtualTrees, tfa_model, tfa_profiles, tfa_ui, tfa_sec, tfa_vol;

type
  TGetRootFunc = function: TDirNode of object;
  TGetPathFunc = function: string of object;

  TSecThread = class(TThread)
  protected
    procedure Execute; override;
  public
    R: TSecResult;
    Items: TSecItemArray;
    Cancel: Boolean;
    PDone, PTotal: Int64;
    procedure Prog(Done, Total: Int64; const Path: string);
  end;

  TVolThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Root: string;
    Demo: Boolean;
    R: TVolResult;
    Stage: string;
    procedure Prog(const Msg: string);
  end;

  { TSecPanel }

  TSecPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FGetRoot: TGetRootFunc;
    FR: TSecResult;
    FThread, FOld: TSecThread;
    FRows: array of Integer;     // chỉ số phát hiện đang hiện (theo bộ lọc)
    FCat: Integer;               // -1 = tất cả
    Bar1, InfoBar, Side, Advice: TPanel;
    ChkAds, ChkOwn: TCheckBox;
    BtnRun, BtnDeep, BtnStop, BtnExport: TTfaButton;
    LblInfo, LblAdvice: TLabel;
    Prog: TProgressBar;
    LvCat, LvOwn: TListView;
    LblOwn: TLabel;
    Tree: TLazVirtualStringTree;
    PopExport, PopTree: TPopupMenu;
    Timer: TTimer;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure LayoutInfo(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure DeepClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure TimerTick(Sender: TObject);
    procedure ExportBtnClick(Sender: TObject);
    procedure ExportHtmlClick(Sender: TObject);
    procedure ExportCsvClick(Sender: TObject);
    procedure CatSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure ShowResult;
    procedure Filter;
    procedure UpdateInfo;
    procedure UpdateButtons;
    procedure ShowAdvice(C: Integer);
    function Finding(Node: PVirtualNode): Integer;
    function FullOf(F: Integer): string;
    procedure TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      TextType: TVSTTextType; var CellText: String);
    procedure TreeBeforeCellPaint(Sender: TBaseVirtualTree; TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; CellPaintMode: TVTCellPaintMode; CellRect: TRect; var ContentRect: TRect);
    procedure TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType);
    procedure TreeFocus(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex);
    procedure TreeHeaderClick(Sender: TVTHeader; HitInfo: TVTHeaderHitInfo);
    procedure TreeDblClick(Sender: TObject);
    procedure MiReveal(Sender: TObject);
    procedure MiCopy(Sender: TObject);
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings; AGetRoot: TGetRootFunc);
    destructor Destroy; override;
    procedure Reset;
    procedure StopAndWait;
    function Busy: Boolean;
    { thẻ được mở: tự kiểm tra nhanh nếu chưa có kết quả }
    procedure Activated;
    procedure RunDeep;
  end;

  { TVolPanel }

  TVolPart = (vpVolumes, vpShares);

  TVolPanel = class(TPanel)
  private
    FPart: TVolPart;
    FMaster, FSlave: TVolPanel;   // vpShares dùng chung kết quả / luồng của panel Ổ đĩa (FMaster)
    FSettings: TAppSettings;
    FGetPath: TGetPathFunc;
    FR: TVolResult;
    FThread, FOld: TVolThread;
    FDone: Boolean;
    Bar1: TPanel;
    BtnRun, BtnExport: TTfaButton;
    LblInfo, LblNotes, LblShares, LblEff: TLabel;
    LvNotes, LvVols, LvShares, LvEff: TListView;
    LvOpenDirs, LvOpen, LvSess, LvProcs: TListView;
    BotPanel, TopArea: TPanel;
    BotPages: TPageControl;
    BotSplit: TSplitter;
    FUserSplit: Boolean;   // người dùng đã tự kéo thanh chia → giữ nguyên chiều cao
    TsVols, TsShares, TsOpen, TsSess, TsProcs: TTabSheet;
    FOpenDirs: TOpenFolderArray;
    PopExport: TPopupMenu;
    Timer: TTimer;
    procedure BuildUI;
    procedure AreaResize(Sender: TObject);
    procedure BotSplitMoved(Sender: TObject);
    procedure LayoutBar(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure TimerTick(Sender: TObject);
    procedure ExportBtnClick(Sender: TObject);
    procedure ExportHtmlClick(Sender: TObject);
    procedure ExportCsvClick(Sender: TObject);
    procedure ShareSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure OpenDirSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure FillOpen(const Folder: string);
    procedure NotesDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
      var DefaultDraw: Boolean);
    procedure ShowResult;
    function Res: TVolResult;
    function Busy: Boolean;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings; AGetPath: TGetPathFunc;
      APart: TVolPart = vpVolumes; AMaster: TVolPanel = nil);
    destructor Destroy; override;
    procedure Reset;
    procedure StopAndWait;
    procedure Activated;
    procedure ShowOpenTab;
    property Result_: TVolResult read FR;
  end;

implementation

uses
  Math, StrUtils, LCLIntf, tfa_i18n, tfa_fmt, tfa_sys, tfa_brand, tfa_services;

type
  { giữ khi dựng lại cửa sổ chính (tfa_services): lần kiểm tra sâu đang chạy + kết quả đang xem (Dấu hiệu bất thường) }
  TSecPark = class(TSvcThreadPark)
    R: TSecResult;
    Cat: Integer;
    procedure StopThread; override;
    destructor Destroy; override;
  end;

  { … và lần kiểm tra ổ đĩa / chia sẻ (WMI) đang chạy + kết quả (Tổng quan ổ đĩa, Thư mục chia sẻ dùng chung) }
  TVolPark = class(TSvcThreadPark)
    R: TVolResult;
    VolDone: Boolean;
    destructor Destroy; override;
  end;

const
  PARK_SEC = 'secpanel';  {noi18n}
  PARK_VOL = 'volpanel';  {noi18n}

procedure TSecPark.StopThread;
begin
  TSecThread(Th).Cancel := True;
end;

destructor TSecPark.Destroy;
begin
  inherited Destroy;   // luồng dùng chung R – dừng trước rồi mới giải phóng R
  R.Free;
end;

destructor TVolPark.Destroy;
var
  tr: TVolResult;
begin
  tr := nil;
  if Th <> nil then
  begin
    Th.WaitFor;   // WMI không huỷ giữa chừng được
    tr := TVolThread(Th).R;
  end;
  inherited Destroy;
  tr.Free;
  R.Free;
end;


{ ---------- luồng ---------- }

procedure TSecThread.Prog(Done, Total: Int64; const Path: string);
begin
  PDone := Done;
  PTotal := Total;
end;

procedure TSecThread.Execute;
begin
  try
    SecDeep(R, Items, @Prog, Cancel);
  except
    on E: Exception do
    begin
      R.Partial := True;
      R.Msg(E.Message);
    end;
  end;
end;

procedure TVolThread.Prog(const Msg: string);
begin
  Stage := Msg;
end;

procedure TVolThread.Execute;
begin
  try
    if Demo then
      R := DemoVolumes(Root)
    else
      R := CheckVolumes(Root, @Prog);
  except
    on E: Exception do
    begin
      if R = nil then
        R := TVolResult.Create;
      R.Root := Root;
      R.Msg(E.Message);
    end;
  end;
end;

{ ---------- tiện ích chung ---------- }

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

function MkLv(AOwner: TComponent; AParent: TWinControl): TListView;
begin
  Result := TListView.Create(AOwner);
  Result.Parent := AParent;
  Result.ViewStyle := vsReport;
  Result.ReadOnly := True;
  Result.RowSelect := True;
  Result.BorderStyle := bsNone;
end;

procedure AddCol(LV: TListView; const Cap: string; W: Integer; Right: Boolean = False);
var
  c: TListColumn;
begin
  c := LV.Columns.Add;
  c.Caption := Cap;
  c.Width := W;
  if Right then
    c.Alignment := taRightJustify;
end;

function NewMi(Menu: TPopupMenu; const Cap, AIcon: string; AClick: TNotifyEvent): TMenuItem;
begin
  Result := TMenuItem.Create(Menu);
  Result.Caption := Cap;
  Result.OnClick := AClick;
  if AIcon <> '' then
    Result.ImageIndex := AddIconToList(Menu.Images, AIcon, 'D');
  Menu.Items.Add(Result);
end;

function RootTag(const Root: string): string;
begin
  Result := ExtractFileName(ExcludeTrailingPathDelimiter(Root));
  if (Result = '') or (Pos(':', Result) > 0) then
    Result := StringReplace(StringReplace(StringReplace(Root, ':', '', [rfReplaceAll]), '\', '', [rfReplaceAll]), '/', '',
      [rfReplaceAll]);
end;

function AskSave(AOwner: TComponent; S: TAppSettings; const Title, Filter, Ext, Name: string; out FileName: string): Boolean;
var
  d: TSaveDialog;
begin
  d := TSaveDialog.Create(AOwner);
  try
    d.Title := Title;
    d.Filter := Filter;
    d.DefaultExt := Ext;
    d.InitialDir := S.ExportDir;
    d.FileName := SafeFileName(Name) + '.' + Ext;
    d.Options := d.Options + [ofOverwritePrompt];
    Result := d.Execute;
    FileName := d.FileName;
    if Result then
    begin
      S.ExportDir := ExtractFileDir(d.FileName);
      S.Save;
    end;
  finally
    d.Free;
  end;
end;

{ ================= TSecPanel ================= }

constructor TSecPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings; AGetRoot: TGetRootFunc);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  FSettings := ASettings;
  FGetRoot := AGetRoot;
  FCat := -1;
  BevelOuter := bvNone;
  Color := clWhite;
  BuildUI;
  UpdateInfo;
  UpdateButtons;
  TakeParked;
end;

{ dựng lại cửa sổ chính: nhận lần kiểm tra đang chạy / kết quả đang xem }
procedure TSecPanel.TakeParked;
var
  pk: TSecPark;
  done: Boolean;
begin
  pk := TSecPark(SvcTake(PARK_SEC));
  if pk = nil then
    Exit;
  try
    FR := pk.R;
    pk.R := nil;
    FCat := pk.Cat;
    FThread := TSecThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  if FThread <> nil then
  begin
    Prog.Visible := True;
    LayoutInfo(nil);
    Timer.Enabled := True;
    UpdateButtons;
    if done then
      ThreadDone(FThread);
  end
  else if FR <> nil then
  begin
    ShowResult;
    UpdateButtons;
  end;
end;

destructor TSecPanel.Destroy;
var
  pk: TSecPark;
begin
  if SvcRebuilding then
  begin
    pk := TSecPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    if Tree <> nil then
      Tree.Clear;
    FRows := nil;
    pk.R := FR;
    FR := nil;
    pk.Cat := FCat;
    SvcPark(PARK_SEC, pk);
  end;
  StopAndWait;
  if Tree <> nil then
    Tree.Clear;
  FreeAndNil(FR);
  inherited Destroy;
end;

function TSecPanel.Busy: Boolean;
begin
  Result := FThread <> nil;
end;

procedure TSecPanel.StopAndWait;
begin
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  if (Timer = nil) or (FThread = nil) then
    Exit;
  FThread.Cancel := True;
  FThread.OnTerminate := nil;
  FThread.WaitFor;
  FreeAndNil(FThread);   // R thuộc FR – không giải phóng ở đây
  Timer.Enabled := False;
  Prog.Visible := False;
end;

procedure TSecPanel.Reset;
begin
  StopAndWait;
  Tree.Clear;
  FRows := nil;
  FreeAndNil(FR);
  LvCat.Items.Clear;
  LvOwn.Items.Clear;
  UpdateInfo;
  UpdateButtons;
end;

procedure TSecPanel.BuildUI;
var
  sp: TSplitter;

  procedure AddTreeCol(const Cap: string; W: Integer; Right: Boolean = False);
  begin
    with Tree.Header.Columns.Add do
    begin
      Text := Cap;
      Width := W;
      if Right then
        Alignment := taRightJustify;
    end;
  end;

begin
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(44);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar;
  BtnRun := MkBtn(Bar1, bkLight, _('Kiểm tra nhanh'), 'refresh-cw', @RunClick);
  BtnRun.Hint := _('Kiểm tra lại từ kết quả quét (không đọc thêm đĩa): dấu hiệu mã độc tống tiền, EFS, CLSID, file ẩn, đường dẫn dài, tên lỗi…');
  BtnDeep := MkBtn(Bar1, bkPrimary, _('Kiểm tra sâu'), 'scan-search', @DeepClick);
  BtnDeep.Hint := _('Đọc thêm đĩa (chạy nền): luồng dữ liệu phụ (ADS), người dùng & tác nhân khôi phục EFS, desktop.ini, chủ sở hữu file');
  ChkAds := TCheckBox.Create(Self);
  ChkAds.Parent := Bar1;
  ChkAds.Caption := _('Luồng dữ liệu phụ (ADS)');
  ChkAds.Checked := True;
  ChkOwn := TCheckBox.Create(Self);
  ChkOwn.Parent := Bar1;
  ChkOwn.Caption := _('Chủ sở hữu');
  ChkOwn.Checked := True;
  BtnStop := MkBtn(Bar1, bkLight, _('Dừng'), 'square', @StopClick);
  BtnExport := MkBtn(Bar1, bkLight, _('Xuất báo cáo'), 'file-down', @ExportBtnClick);
  PopExport := TPopupMenu.Create(Self);
  PopExport.Images := MakeImageList(Self, S(16));
  NewMi(PopExport, _('Báo cáo HTML (in / lưu PDF từ trình duyệt)…'), 'file-text', @ExportHtmlClick);
  NewMi(PopExport, _('Danh sách CSV (Excel)…'), 'sheet', @ExportCsvClick);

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

  Advice := TPanel.Create(Self);
  Advice.Parent := Self;
  Advice.Align := alBottom;
  Advice.Height := S(58);
  Advice.BevelOuter := bvNone;
  Advice.Color := HexToColor('#EFF6FF');
  LblAdvice := TLabel.Create(Self);
  LblAdvice.Parent := Advice;
  LblAdvice.ShowAccelChar := False;
  LblAdvice.WordWrap := True;
  LblAdvice.AutoSize := False;
  LblAdvice.Align := alClient;
  LblAdvice.BorderSpacing.Around := S(8);
  LblAdvice.Font.Color := HexToColor('#1E3A8A');

  Side := TPanel.Create(Self);
  Side.Parent := Self;
  Side.Align := alLeft;
  Side.Width := S(300);
  Side.BevelOuter := bvNone;
  Side.Color := clWhite;
  sp := TSplitter.Create(Self);
  sp.Parent := Self;
  sp.Align := alLeft;
  sp.Left := Side.Width + 1;
  sp.Width := S(5);
  with MkLbl(Side, _('Loại vấn đề')) do
  begin
    Align := alTop;
    BorderSpacing.Around := S(6);
  end;
  LvCat := MkLv(Self, Side);
  LvCat.Top := S(40);
  LvCat.Align := alTop;
  LvCat.Height := S(240);
  AddCol(LvCat, _('Loại vấn đề'), S(210));
  AddCol(LvCat, _('Số'), S(60), True);
  LvCat.OnSelectItem := @CatSelect;
  LblOwn := MkLbl(Side, _('Dung lượng theo chủ sở hữu'));
  LblOwn.Top := S(400);
  LblOwn.Align := alTop;
  LblOwn.BorderSpacing.Around := S(6);
  LvOwn := MkLv(Self, Side);
  LvOwn.Align := alClient;
  AddCol(LvOwn, _('Chủ sở hữu'), S(190));
  AddCol(LvOwn, _('Dung lượng'), S(84), True);

  Tree := TLazVirtualStringTree.Create(Self);
  Tree.Parent := Self;
  Tree.Align := alClient;
  Tree.BorderStyle := bsNone;
  Tree.DefaultNodeHeight := S(24);
  Tree.Header.Height := S(28);
  Tree.Header.Options := [hoVisible, hoColumnResize, hoDblClickResize, hoShowHint, hoShowSortGlyphs];
  Tree.Header.Font.Name := UIFontHead;
  Tree.Header.Font.Style := [fsBold];
  Tree.Header.ParentFont := False;
  Tree.Font.Name := UIFontBody;
  Tree.Font.Size := FS(9);
  Tree.TreeOptions.PaintOptions := [toThemeAware, toUseBlendedImages, toHotTrack, toUseExplorerTheme, toHideFocusRect];
  Tree.TreeOptions.SelectionOptions := [toFullRowSelect, toRightClickSelect];
  Tree.TreeOptions.MiscOptions := [toFullRepaintOnResize, toWheelPanning];
  Tree.HintMode := hmTooltip;
  Tree.ShowHint := True;
  AddTreeCol(_('Mức'), S(96));
  AddTreeCol(_('Loại vấn đề'), S(190));
  AddTreeCol(_('Đường dẫn'), S(330));
  AddTreeCol(_('Số mục'), S(70), True);
  AddTreeCol(_('Dung lượng'), S(86), True);
  AddTreeCol(_('Chi tiết'), S(420));
  Tree.OnGetText := @TreeGetText;
  Tree.OnBeforeCellPaint := @TreeBeforeCellPaint;
  Tree.OnPaintText := @TreePaintText;
  Tree.OnFocusChanged := @TreeFocus;
  Tree.OnHeaderClick := @TreeHeaderClick;
  Tree.OnDblClick := @TreeDblClick;
  PopTree := TPopupMenu.Create(Self);
  PopTree.Images := MakeImageList(Self, S(16));
  NewMi(PopTree, _('Mở thư mục chứa'), 'folder-open', @MiReveal);
  NewMi(PopTree, _('Sao chép đường dẫn'), 'copy', @MiCopy).ShortCut := ShortCut(VK_C, [ssCtrl]);
  Tree.PopupMenu := PopTree;

  Timer := TTimer.Create(Self);
  Timer.Interval := 250;
  Timer.Enabled := False;
  Timer.OnTimer := @TimerTick;
  ShowAdvice(-1);
end;

procedure TSecPanel.LayoutBar(Sender: TObject);
var
  x, y: Integer;
begin
  if not Bar1.HandleAllocated then
    Exit;
  y := (Bar1.Height - S(30)) div 2;
  x := S(10);
  BtnRun.SetBounds(x, y, BtnRun.Width, S(30));
  Inc(x, BtnRun.Width + S(8));
  BtnDeep.SetBounds(x, y, BtnDeep.Width, S(30));
  Inc(x, BtnDeep.Width + S(10));
  ChkAds.SetBounds(x, y + S(5), Bar1.Canvas.TextWidth(ChkAds.Caption) + S(30), S(22));
  Inc(x, ChkAds.Width + S(6));
  ChkOwn.SetBounds(x, y + S(5), Bar1.Canvas.TextWidth(ChkOwn.Caption) + S(30), S(22));
  Inc(x, ChkOwn.Width + S(8));
  BtnStop.SetBounds(x, y, BtnStop.Width, S(30));
  BtnExport.SetBounds(Max(x + BtnStop.Width + S(8), Bar1.Width - S(10) - BtnExport.Width), y, BtnExport.Width, S(30));
end;

procedure TSecPanel.LayoutInfo(Sender: TObject);
begin
  if Prog.Visible then
  begin
    Prog.SetBounds(InfoBar.Width - S(230), (InfoBar.Height - S(14)) div 2, S(220), S(14));
    LblInfo.SetBounds(S(12), 0, InfoBar.Width - S(250), InfoBar.Height);
  end
  else
    LblInfo.SetBounds(S(12), 0, InfoBar.Width - S(24), InfoBar.Height);
end;

procedure TSecPanel.UpdateButtons;
begin
  BtnRun.Enabled := not Busy;
  BtnDeep.Enabled := not Busy and (FR <> nil);
  BtnStop.Enabled := Busy;
  BtnExport.Enabled := (FR <> nil) and not Busy;
  ChkAds.Enabled := not Busy;
  ChkOwn.Enabled := not Busy;
end;

procedure TSecPanel.UpdateInfo;
var
  l: TSecLevel;
  s: string;
begin
  if FR = nil then
  begin
    LblInfo.Caption := _('Hãy quét một ổ đĩa / thư mục trước – kiểm tra nhanh tự chạy khi mở thẻ này.');
    Exit;
  end;
  s := '';
  for l := slHigh to slInfo do
    s := s + IfThen(s <> '', ' · ') + SecLevelName(l) + ': ' + FmtInt(FR.LevelCount(l));
  s := Format(_('%s phát hiện (%s) · %s file đã xét'), [FmtInt(Length(FR.Findings)), s, FmtInt(FR.FilesSeen)]);
  if FR.DeepDone then
    s := s + _(' · đã kiểm tra sâu') + IfThen(FR.ZoneFiles > 0, Format(_(' · %s file tải từ Internet (Zone.Identifier)'),
      [FmtInt(FR.ZoneFiles)]))
  else if FR.Partial then
    s := s + _(' · kiểm tra sâu dừng giữa chừng')
  else
    s := s + _(' · chưa kiểm tra sâu (ADS, EFS, chủ sở hữu)');
  LblInfo.Caption := s;
end;

procedure TSecPanel.ShowAdvice(C: Integer);
begin
  if C < 0 then
    LblAdvice.Caption := _('Chỉ đọc: tFolderAudit không đổi tên, không xoá, không đổi thuộc tính hay quyền. Các dấu hiệu là gợi ý để kiểm tra – có thể báo nhầm. Chọn một nhóm / dòng để xem ý nghĩa & khuyến nghị.')
  else
    LblAdvice.Caption := SecCatName(C) + ': ' + SecCatAdvice(C);
end;

procedure TSecPanel.Activated;
begin
  if (FR = nil) and not Busy then
    RunClick(nil);
end;

procedure TSecPanel.RunClick(Sender: TObject);
var
  root: TDirNode;
  o: TSecOptions;
begin
  if Busy then
    Exit;
  root := nil;
  if Assigned(FGetRoot) then
    root := FGetRoot();
  if root = nil then
  begin
    UpdateInfo;
    Exit;
  end;
  Screen.Cursor := crHourGlass;
  try
    o := DefaultSecOptions;
    Tree.Clear;
    FreeAndNil(FR);
    FR := SecQuick(root, o);
    FR.Root := root.FullPath;
  finally
    Screen.Cursor := crDefault;
  end;
  ShowResult;
  UpdateButtons;
end;

procedure TSecPanel.RunDeep;
begin
  if FR = nil then
    RunClick(nil);
  DeepClick(nil);
end;

procedure TSecPanel.DeepClick(Sender: TObject);
var
  root: TDirNode;
  o: TSecOptions;
begin
  if Busy then
    Exit;
  root := nil;
  if Assigned(FGetRoot) then
    root := FGetRoot();
  if root = nil then
    Exit;
  o := DefaultSecOptions;
  o.Deep := True;
  o.Ads := ChkAds.Checked;
  o.Owners := ChkOwn.Checked;
  Tree.Clear;
  FreeAndNil(FR);
  FR := SecQuick(root, o);
  FR.Root := root.FullPath;
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  FThread := TSecThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.R := FR;
  FThread.Items := SecCollect(root, o);
  FThread.OnTerminate := @ThreadDone;
  Prog.Position := 0;
  Prog.Visible := True;
  LayoutInfo(nil);
  LblInfo.Caption := Format(_('Đang kiểm tra sâu %s mục…'), [FmtInt(Length(FThread.Items))]);
  ShowResult;
  UpdateButtons;
  Timer.Enabled := True;
  FThread.Start;
end;

procedure TSecPanel.StopClick(Sender: TObject);
begin
  if FThread <> nil then
    FThread.Cancel := True;
end;

procedure TSecPanel.TimerTick(Sender: TObject);
begin
  if FThread = nil then
  begin
    Timer.Enabled := False;
    Exit;
  end;
  if FThread.PTotal > 0 then
  begin
    Prog.Position := Integer(FThread.PDone * 1000 div FThread.PTotal);
    LblInfo.Caption := Format(_('Đang kiểm tra sâu: %s / %s mục…'), [FmtInt(FThread.PDone), FmtInt(FThread.PTotal)]);
  end;
end;

procedure TSecPanel.ThreadDone(Sender: TObject);
begin
  Timer.Enabled := False;
  Prog.Visible := False;
  LayoutInfo(nil);
  FOld := FThread;     // không giải phóng luồng trong OnTerminate của chính nó
  FThread := nil;
  ShowResult;
  UpdateButtons;
end;

procedure TSecPanel.ShowResult;
var
  c, n: Integer;
  it: TListItem;
  total: Int64;
begin
  LvCat.Items.BeginUpdate;
  try
    LvCat.Items.Clear;
    if FR <> nil then
    begin
      it := LvCat.Items.Add;
      it.Caption := _('Tất cả');
      it.SubItems.Add(FmtInt(Length(FR.Findings)));
      it.Data := Pointer(PtrInt(-1));
      for c := 0 to SEC_CATS - 1 do
      begin
        n := FR.CatCount(c);
        if n = 0 then
          Continue;
        it := LvCat.Items.Add;
        it.Caption := SecCatName(c);
        it.SubItems.Add(FmtInt(n));
        it.Data := Pointer(PtrInt(c));
      end;
    end;
  finally
    LvCat.Items.EndUpdate;
  end;
  LvOwn.Items.BeginUpdate;
  try
    LvOwn.Items.Clear;
    if FR <> nil then
    begin
      total := 0;
      for c := 0 to High(FR.Owners) do
        Inc(total, FR.Owners[c].Size);
      for c := 0 to Min(High(FR.Owners), 499) do
      begin
        it := LvOwn.Items.Add;
        it.Caption := FR.Owners[c].Account + IfThen(FR.Owners[c].Orphan, _(' – tài khoản không xác định'));
        it.SubItems.Add(FmtSize(FR.Owners[c].Size));
      end;
    end;
  finally
    LvOwn.Items.EndUpdate;
  end;
  LblOwn.Caption := IfThen((FR <> nil) and (Length(FR.Owners) > 0), Format(_('Dung lượng theo chủ sở hữu (%d)'),
    [Length(FR.Owners)]), _('Dung lượng theo chủ sở hữu – cần kiểm tra sâu'));
  FCat := -1;
  Filter;
  UpdateInfo;
end;

procedure TSecPanel.Filter;
var
  i, n: Integer;
begin
  Tree.Clear;
  FRows := nil;
  if FR = nil then
    Exit;
  SetLength(FRows, Length(FR.Findings));
  n := 0;
  for i := 0 to High(FR.Findings) do
    if (FCat < 0) or (FR.Findings[i].Cat = FCat) then
    begin
      FRows[n] := i;
      Inc(n);
    end;
  SetLength(FRows, n);
  Tree.RootNodeCount := n;
  ShowAdvice(FCat);
end;

procedure TSecPanel.CatSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if not Selected or (Item = nil) then
    Exit;
  FCat := PtrInt(Item.Data);
  Filter;
end;

function TSecPanel.Finding(Node: PVirtualNode): Integer;
begin
  Result := -1;
  if (Node <> nil) and (FR <> nil) and (Integer(Node^.Index) < Length(FRows)) then
    Result := FRows[Node^.Index];
end;

function TSecPanel.FullOf(F: Integer): string;
begin
  if FR.Findings[F].Rel = '' then
    Result := FR.Root
  else
    Result := IncludeTrailingPathDelimiter(FR.Root) + FR.Findings[F].Rel;
end;

procedure TSecPanel.TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  TextType: TVSTTextType; var CellText: String);
var
  f: Integer;
begin
  CellText := '';
  f := Finding(Node);
  if f < 0 then
    Exit;
  with FR.Findings[f] do
    case Column of
      0: CellText := SecLevelName(Level);
      1: CellText := SecCatName(Cat);
      2: CellText := IfThen(Rel = '', '(' + _('thư mục gốc') + ')', Rel);
      3: if Count > 0 then CellText := FmtInt(Count);
      4: if Size > 0 then CellText := FmtSize(Size);
      5: CellText := Detail;
    end;
end;

procedure TSecPanel.TreeBeforeCellPaint(Sender: TBaseVirtualTree; TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; CellPaintMode: TVTCellPaintMode; CellRect: TRect; var ContentRect: TRect);
var
  f, d, cy: Integer;
begin
  if Column <> 0 then
    Exit;
  f := Finding(Node);
  if f < 0 then
    Exit;
  d := S(10);
  cy := (CellRect.Top + CellRect.Bottom) div 2;
  TargetCanvas.Brush.Color := HexToColor(SecLevelColor(FR.Findings[f].Level));
  TargetCanvas.Pen.Color := TargetCanvas.Brush.Color;
  TargetCanvas.Ellipse(CellRect.Left + S(6), cy - d div 2, CellRect.Left + S(6) + d, cy + d div 2);
  ContentRect.Left := CellRect.Left + S(14);
end;

procedure TSecPanel.TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; TextType: TVSTTextType);
var
  f: Integer;
begin
  f := Finding(Node);
  if f < 0 then
    Exit;
  if (Column = 0) and (FR.Findings[f].Level = slHigh) then
  begin
    TargetCanvas.Font.Style := [fsBold];
    TargetCanvas.Font.Color := HexToColor(SecLevelColor(slHigh));
  end
  else if Column = 5 then
    TargetCanvas.Font.Color := ClrMuted;
end;

procedure TSecPanel.TreeFocus(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex);
var
  f: Integer;
begin
  f := Finding(Node);
  if f >= 0 then
    ShowAdvice(FR.Findings[f].Cat);
end;

procedure TSecPanel.TreeHeaderClick(Sender: TVTHeader; HitInfo: TVTHeaderHitInfo);
var
  col, i, j, t: Integer;
  asc: Boolean;

  function Cmp(A, B: Integer): Integer;
  begin
    with FR do
      case col of
        0: Result := Ord(Findings[A].Level) - Ord(Findings[B].Level);
        1: Result := Findings[A].Cat - Findings[B].Cat;
        3: Result := CompareValue(Findings[A].Count, Findings[B].Count);
        4: Result := CompareValue(Findings[A].Size, Findings[B].Size);
        5: Result := CompareText(Findings[A].Detail, Findings[B].Detail);
      else
        Result := CompareText(Findings[A].Rel, Findings[B].Rel);
      end;
    if not asc then
      Result := -Result;
  end;

begin
  if (FR = nil) or (HitInfo.Column < 0) then
    Exit;
  col := HitInfo.Column;
  if Tree.Header.SortColumn = col then
    asc := Tree.Header.SortDirection = sdDescending
  else
    asc := col in [0, 1, 2, 5];
  Tree.Header.SortColumn := col;
  if asc then
    Tree.Header.SortDirection := sdAscending
  else
    Tree.Header.SortDirection := sdDescending;
  // sắp xếp chèn – danh sách đang lọc thường nhỏ
  for i := 1 to High(FRows) do
  begin
    t := FRows[i];
    j := i - 1;
    while (j >= 0) and (Cmp(FRows[j], t) > 0) do
    begin
      FRows[j + 1] := FRows[j];
      Dec(j);
    end;
    FRows[j + 1] := t;
  end;
  Tree.Invalidate;
end;

procedure TSecPanel.TreeDblClick(Sender: TObject);
begin
  MiReveal(nil);
end;

procedure TSecPanel.MiReveal(Sender: TObject);
var
  f: Integer;
begin
  f := Finding(Tree.FocusedNode);
  if f >= 0 then
    RevealInExplorer(FullOf(f));
end;

procedure TSecPanel.MiCopy(Sender: TObject);
var
  f: Integer;
begin
  f := Finding(Tree.FocusedNode);
  if f >= 0 then
    Clipboard.AsText := FullOf(f);
end;

procedure TSecPanel.ExportBtnClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnExport.ClientToScreen(Point(0, BtnExport.Height));
  PopExport.PopUp(p.X, p.Y);
end;

procedure TSecPanel.ExportHtmlClick(Sender: TObject);
var
  fn: string;
begin
  if (FR = nil) or not AskSave(Self, FSettings, _('Xuất báo cáo bảo mật'), _('Trang HTML|*.html'), 'html',
    _('BaoMat') + '_' + RootTag(FR.Root) + '_' + FormatDateTime('yyyymmdd-hhnn', FR.When), fn) then
    Exit;
  WriteSecHtml(FR, nil, fn);
  if FSettings.OpenAfter then
    ShellOpen(fn);
  LblInfo.Caption := _('Đã xuất: ') + fn;
end;

procedure TSecPanel.ExportCsvClick(Sender: TObject);
var
  fn: string;
begin
  if (FR = nil) or not AskSave(Self, FSettings, _('Xuất danh sách phát hiện'), _('CSV (Excel)|*.csv'), 'csv',
    _('BaoMat') + '_' + RootTag(FR.Root) + '_' + FormatDateTime('yyyymmdd-hhnn', FR.When), fn) then
    Exit;
  WriteSecCsv(FR, fn);
  if FSettings.OpenAfter then
    ShellOpen(fn);
  LblInfo.Caption := _('Đã xuất: ') + fn;
end;

{ ================= TVolPanel ================= }

constructor TVolPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings; AGetPath: TGetPathFunc;
  APart: TVolPart; AMaster: TVolPanel);
begin
  inherited Create(AOwner);
  FPart := APart;
  FMaster := AMaster;
  if FMaster <> nil then
    FMaster.FSlave := Self;
  Parent := AParent;
  Align := alClient;
  FSettings := ASettings;
  FGetPath := AGetPath;
  BevelOuter := bvNone;
  Color := clWhite;
  BuildUI;
  if FMaster = nil then
    TakeParked;
end;

{ dựng lại cửa sổ chính: nhận lần kiểm tra đang chạy / kết quả (chỉ panel chính – Thư mục chia sẻ đọc qua FMaster) }
procedure TVolPanel.TakeParked;
var
  pk: TVolPark;
  done: Boolean;
begin
  pk := TVolPark(SvcTake(PARK_VOL));
  if pk = nil then
    Exit;
  try
    FR := pk.R;
    pk.R := nil;
    FDone := pk.VolDone;
    FThread := TVolThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  ShowResult;
  if FThread <> nil then
  begin
    BtnRun.Enabled := False;
    BtnExport.Enabled := False;
    LblInfo.Caption := _('Đang kiểm tra…');
    Timer.Enabled := True;
    if done then
      ThreadDone(FThread);
  end;
end;

destructor TVolPanel.Destroy;
var
  pk: TVolPark;
begin
  if SvcRebuilding and (FMaster = nil) then
  begin
    pk := TVolPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    pk.R := FR;
    FR := nil;
    pk.VolDone := FDone;
    SvcPark(PARK_VOL, pk);
    if FSlave <> nil then
      FSlave.FMaster := nil;
  end;
  if (FMaster <> nil) and (FMaster.FSlave = Self) then
    FMaster.FSlave := nil;
  StopAndWait;
  FreeAndNil(FR);
  inherited Destroy;
end;

procedure TVolPanel.StopAndWait;
begin
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  if FThread = nil then
    Exit;
  FThread.OnTerminate := nil;
  FThread.WaitFor;   // WMI không huỷ giữa chừng được – thường vài giây
  FThread.R.Free;
  FreeAndNil(FThread);
  Timer.Enabled := False;
end;

procedure TVolPanel.Reset;
begin
  if FMaster <> nil then
  begin
    FMaster.Reset;
    Exit;
  end;
  StopAndWait;
  FreeAndNil(FR);
  FDone := False;
  ShowResult;
  if FSlave <> nil then
    FSlave.ShowResult;
end;

function TVolPanel.Res: TVolResult;
begin
  if FMaster <> nil then
    Result := FMaster.FR
  else
    Result := FR;
end;

function TVolPanel.Busy: Boolean;
begin
  if FMaster <> nil then
    Result := FMaster.FThread <> nil
  else
    Result := FThread <> nil;
end;

procedure TVolPanel.BuildUI;
var
  sp: TSplitter;
  side: TPanel;

  function Lbl(AParent: TWinControl; const Cap: string): TLabel;
  begin
    Result := MkLbl(AParent, Cap);
    Result.Align := alTop;
    Result.BorderSpacing.Left := S(8);
    Result.BorderSpacing.Top := S(6);
    Result.BorderSpacing.Bottom := S(4);
  end;

begin
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(44);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar;
  BtnRun := MkBtn(Bar1, bkPrimary, _('Kiểm tra'), 'refresh-cw', @RunClick);
  BtnRun.Hint := _('Đọc BitLocker, Shadow Copy, hạn mức và chia sẻ SMB của ổ / máy chủ chứa thư mục đang chọn (chỉ đọc, cần quyền quản trị)');
  BtnExport := MkBtn(Bar1, bkLight, _('Xuất báo cáo'), 'file-down', @ExportBtnClick);
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := Bar1;
  LblInfo.ShowAccelChar := False;
  LblInfo.AutoSize := False;
  LblInfo.Layout := tlCenter;
  LblInfo.Font.Color := ClrText;
  PopExport := TPopupMenu.Create(Self);
  PopExport.Images := MakeImageList(Self, S(16));
  NewMi(PopExport, _('Báo cáo HTML (in / lưu PDF từ trình duyệt)…'), 'file-text', @ExportHtmlClick);
  NewMi(PopExport, _('Danh sách CSV (Excel)…'), 'sheet', @ExportCsvClick);

  // dưới: thẻ Ổ đĩa | Chia sẻ & quyền hiệu lực | File đang mở | Phiên SMB | Tiến trình khoá file
  BotPages := TPageControl.Create(Self);
  BotPages.Parent := Self;
  BotPages.Align := alBottom;
  BotPages.Height := S(240);
  BotPages.Constraints.MinHeight := S(120);
  BotSplit := TSplitter.Create(Self);
  BotSplit.Parent := Self;
  BotSplit.Align := alBottom;
  BotSplit.Height := S(5);
  BotSplit.MinSize := S(120);
  BotSplit.ResizeStyle := rsUpdate;
  BotSplit.OnMoved := @BotSplitMoved;
  // trên: Cần chú ý + Ổ đĩa trong một khung riêng (tự cắt) – cửa sổ thấp thì không đè lên dãy thẻ phía dưới
  TopArea := TPanel.Create(Self);
  TopArea.Parent := Self;
  TopArea.Align := alClient;
  TopArea.BevelOuter := bvNone;
  TopArea.Color := clWhite;
  TopArea.Constraints.MinHeight := S(120);
  OnResize := @AreaResize;
  TsVols := BotPages.AddTabSheet;
  TsVols.Caption := _('Ổ đĩa: BitLocker · Shadow Copy · hạn mức');
  TsShares := BotPages.AddTabSheet;
  TsShares.Caption := _('Chia sẻ && quyền hiệu lực');
  TsSess := BotPages.AddTabSheet;
  TsSess.Caption := _('Phiên SMB');
  TsOpen := BotPages.AddTabSheet;
  TsOpen.Caption := _('File đang mở');
  TsProcs := BotPages.AddTabSheet;
  TsProcs.Caption := _('Tiến trình khoá file');
  BotPanel := TPanel.Create(Self);
  BotPanel.Parent := TsShares;
  BotPanel.Align := alClient;
  BotPanel.BevelOuter := bvNone;
  BotPanel.Color := clWhite;
  // File đang mở: theo thư mục | danh sách file
  side := TPanel.Create(Self);
  side.Parent := TsOpen;
  side.Align := alLeft;
  side.Width := S(430);
  side.BevelOuter := bvNone;
  side.Color := clWhite;
  LvOpenDirs := MkLv(Self, side);
  LvOpenDirs.Align := alClient;
  AddCol(LvOpenDirs, _('Thư mục'), S(230));
  AddCol(LvOpenDirs, _('File'), S(50), True);
  AddCol(LvOpenDirs, _('Ghi'), S(46), True);
  AddCol(LvOpenDirs, _('Người dùng'), S(200));
  LvOpenDirs.OnSelectItem := @OpenDirSelect;
  sp := TSplitter.Create(Self);
  sp.Parent := TsOpen;
  sp.Align := alLeft;
  sp.Left := side.Width + 1;
  sp.Width := S(5);
  LvOpen := MkLv(Self, TsOpen);
  LvOpen.Align := alClient;
  AddCol(LvOpen, _('File'), S(360));
  AddCol(LvOpen, _('Người dùng'), S(150));
  AddCol(LvOpen, _('Chế độ mở'), S(110));
  AddCol(LvOpen, _('Khoá'), S(56), True);
  LvSess := MkLv(Self, TsSess);
  LvSess.Align := alClient;
  AddCol(LvSess, _('Máy'), S(180));
  AddCol(LvSess, _('Người dùng'), S(200));
  AddCol(LvSess, _('File mở'), S(70), True);
  AddCol(LvSess, _('Đã kết nối'), S(130), True);
  AddCol(LvSess, _('Không hoạt động'), S(140), True);
  LvProcs := MkLv(Self, TsProcs);
  LvProcs.Align := alClient;
  AddCol(LvProcs, _('Ứng dụng'), S(300));
  AddCol(LvProcs, 'PID', S(70), True);
  AddCol(LvProcs, _('Dịch vụ'), S(140));
  AddCol(LvProcs, _('Loại'), S(200));

  side := TPanel.Create(Self);
  side.Parent := BotPanel;
  side.Align := alLeft;
  side.Width := S(470);
  side.BevelOuter := bvNone;
  side.Color := clWhite;
  LblShares := Lbl(side, _('Chia sẻ SMB'));
  LvShares := MkLv(Self, side);
  LvShares.Align := alClient;
  sp := TSplitter.Create(Self);
  sp.Parent := BotPanel;
  sp.Align := alLeft;
  sp.Left := side.Width + 1;
  sp.Width := S(5);
  AddCol(LvShares, _('Chia sẻ'), S(130));
  AddCol(LvShares, _('Đường dẫn'), S(210));
  AddCol(LvShares, _('Phiên'), S(56), True);
  LvShares.OnSelectItem := @ShareSelect;
  LblEff := Lbl(BotPanel, _('Quyền hiệu lực qua mạng = chặt hơn giữa quyền chia sẻ và NTFS'));
  LvEff := MkLv(Self, BotPanel);
  LvEff.Align := alClient;
  AddCol(LvEff, _('Tài khoản / nhóm'), S(230));
  AddCol(LvEff, _('Quyền chia sẻ'), S(120));
  AddCol(LvEff, _('Quyền NTFS (gốc)'), S(150));
  AddCol(LvEff, _('Quyền hiệu lực qua mạng'), S(150));

  LblNotes := Lbl(TopArea, _('Cần chú ý'));
  LblNotes.Top := 0;
  LvNotes := MkLv(Self, TopArea);
  LvNotes.Top := S(30);
  AddCol(LvNotes, _('Mức'), S(96));
  AddCol(LvNotes, _('Mục'), S(110));
  AddCol(LvNotes, _('Phát hiện'), S(360));
  AddCol(LvNotes, _('Chi tiết & khuyến nghị'), S(560));
  LvNotes.OnCustomDrawSubItem := @NotesDraw;
  LvNotes.Align := alClient;
  LvVols := MkLv(Self, TsVols);
  LvVols.Align := alClient;
  AddCol(LvVols, _('Ổ'), S(130));
  AddCol(LvVols, _('Dung lượng'), S(90), True);
  AddCol(LvVols, _('Còn trống'), S(90), True);
  AddCol(LvVols, 'BitLocker', S(250));
  AddCol(LvVols, 'Shadow Copy', S(300));
  AddCol(LvVols, _('Hạn mức'), S(200));

  Timer := TTimer.Create(Self);
  Timer.Interval := 250;
  Timer.Enabled := False;
  Timer.OnTimer := @TimerTick;
  if FPart = vpShares then
  begin
    // thẻ Thư mục chia sẻ: chỉ Chia sẻ · Phiên SMB · File đang mở · Tiến trình khoá file (như Computer Management › Shared Folders)
    TopArea.Visible := False;
    BotSplit.Visible := False;
    BotPages.Align := alClient;
    TsVols.TabVisible := False;
    BotPages.ActivePage := TsShares;
    BtnRun.Hint := _('Đọc chia sẻ SMB, quyền hiệu lực, phiên và file đang mở của máy chủ chứa thư mục đang chọn (chỉ đọc, cần quyền quản trị)');
  end
  else
  begin
    TsShares.TabVisible := False;
    TsOpen.TabVisible := False;
    TsSess.TabVisible := False;
    TsProcs.TabVisible := False;
  end;
  ShowResult;
end;

procedure TVolPanel.LayoutBar(Sender: TObject);
var
  y, x: Integer;
begin
  if not Bar1.HandleAllocated then
    Exit;
  y := (Bar1.Height - S(30)) div 2;
  BtnRun.SetBounds(S(10), y, BtnRun.Width, S(30));
  BtnExport.SetBounds(Bar1.Width - S(10) - BtnExport.Width, y, BtnExport.Width, S(30));
  x := S(10) + BtnRun.Width + S(12);
  LblInfo.SetBounds(x, 0, Max(S(50), BtnExport.Left - x - S(10)), Bar1.Height);
end;

{ chia chiều cao theo tỉ lệ (dãy thẻ dưới ~58%, Cần chú ý phần còn lại) cho tới khi người dùng tự kéo thanh chia }
procedure TVolPanel.AreaResize(Sender: TObject);
var
  avail: Integer;
begin
  if FPart = vpShares then
    Exit;
  avail := ClientHeight - Bar1.Height - BotSplit.Height;
  if avail <= 0 then
    Exit;
  if not FUserSplit then
    BotPages.Height := Max(S(120), Min(avail - S(120), avail * 58 div 100));
end;

procedure TVolPanel.BotSplitMoved(Sender: TObject);
begin
  FUserSplit := True;
  AreaResize(nil);
end;

procedure TVolPanel.Activated;
begin
  if FMaster <> nil then
  begin
    FMaster.Activated;
    ShowResult;
    Exit;
  end;
  if not FDone and (FThread = nil) then
    RunClick(nil);
end;

procedure TVolPanel.ShowOpenTab;
begin
  BotPages.ActivePage := TsOpen;
end;

procedure TVolPanel.RunClick(Sender: TObject);
var
  p: string;
begin
  if FMaster <> nil then
  begin
    FMaster.RunClick(Sender);
    Exit;
  end;
  if FThread <> nil then
    Exit;
  p := '';
  if Assigned(FGetPath) then
    p := FGetPath();
  if p = '' then
  begin
    LblInfo.Caption := _('Hãy chọn / quét một ổ đĩa hoặc thư mục trước.');
    Exit;
  end;
  FDone := True;
  FreeAndNil(FR);
  ShowResult;
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  FThread := TVolThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.Root := p;
  FThread.Demo := GetEnvironmentVariable('TFA_DEMO') <> '';
  {$IFNDEF WINDOWS}
  FThread.Demo := True;   // trên Linux chỉ có dữ liệu mẫu để chạy thử giao diện
  {$ENDIF}
  FThread.OnTerminate := @ThreadDone;
  BtnRun.Enabled := False;
  BtnExport.Enabled := False;
  LblInfo.Caption := _('Đang kiểm tra…');
  if FSlave <> nil then
  begin
    FSlave.ShowResult;
    FSlave.LblInfo.Caption := LblInfo.Caption;
  end;
  Timer.Enabled := True;
  FThread.Start;
end;

procedure TVolPanel.TimerTick(Sender: TObject);
begin
  if (FThread <> nil) and (FThread.Stage <> '') then
  begin
    LblInfo.Caption := FThread.Stage;
    if FSlave <> nil then
      FSlave.LblInfo.Caption := FThread.Stage;
  end;
end;

procedure TVolPanel.ThreadDone(Sender: TObject);
begin
  Timer.Enabled := False;
  FR := FThread.R;
  FOld := FThread;     // không giải phóng luồng trong OnTerminate của chính nó
  FThread := nil;
  ShowResult;
  if FSlave <> nil then
    FSlave.ShowResult;
end;

procedure TVolPanel.NotesDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
  var DefaultDraw: Boolean);
begin
  DefaultDraw := True;
  if (Res = nil) or (Item = nil) or (Item.Index > High(Res.Notes)) then
    Exit;
  if SubItem = 0 then
    Sender.Canvas.Font.Color := HexToColor(SecLevelColor(Res.Notes[Item.Index].Level))
  else
    Sender.Canvas.Font.Color := ClrText;
end;

procedure TVolPanel.ShowResult;
var
  i: Integer;
  it: TListItem;
  s: string;
begin
  BtnRun.Enabled := not Busy;
  BtnExport.Enabled := Res <> nil;
  LvNotes.Items.BeginUpdate;
  LvVols.Items.BeginUpdate;
  LvShares.Items.BeginUpdate;
  try
    LvNotes.Items.Clear;
    LvVols.Items.Clear;
    LvShares.Items.Clear;
    LvEff.Items.Clear;
    LvOpenDirs.Items.Clear;
    LvOpen.Items.Clear;
    LvSess.Items.Clear;
    LvProcs.Items.Clear;
    FOpenDirs := nil;
    TsOpen.Caption := _('File đang mở');
    TsSess.Caption := _('Phiên SMB');
    TsProcs.Caption := _('Tiến trình khoá file');
    if Res = nil then
    begin
      if not Busy then
        LblInfo.Caption := IfThen(FPart = vpShares,
          _('Bấm Kiểm tra để đọc chia sẻ, phiên SMB và file đang mở của máy chủ chứa thư mục đang chọn.'),
          _('Bấm Kiểm tra để đọc BitLocker, Shadow Copy, hạn mức và chia sẻ của ổ chứa thư mục đang chọn.'));
      Exit;
    end;
    s := Res.Root + IfThen(Res.Server <> '', _(' · máy chủ ') + Res.Server) +
      IfThen(Res.LocalPath <> '', ' (' + Res.LocalPath + ')') + ' · ' + Format(_('%d mục cần chú ý'), [Length(Res.Notes)]);
    if Res.Demo then
      s := s + _(' · DỮ LIỆU MẪU');
    for i := 0 to High(Res.Msgs) do
      s := s + ' · ' + Res.Msgs[i];
    LblInfo.Caption := s;
    LblInfo.Hint := s;
    LblInfo.ShowHint := True;
    for i := 0 to High(Res.Notes) do
    begin
      it := LvNotes.Items.Add;
      it.Caption := SecLevelName(Res.Notes[i].Level);
      it.SubItems.Add(Res.Notes[i].Area);
      it.SubItems.Add(Res.Notes[i].Title);
      it.SubItems.Add(Trim(Res.Notes[i].Detail + IfThen((Res.Notes[i].Detail <> '') and (Res.Notes[i].Advice <> ''), ' – ') +
        Res.Notes[i].Advice));
    end;
    if Length(Res.Notes) = 0 then
    begin
      it := LvNotes.Items.Add;
      it.Caption := '';
      it.SubItems.Add('');
      it.SubItems.Add(_('Không có mục cần chú ý'));
    end;
    for i := 0 to High(Res.Vols) do
      with Res.Vols[i] do
      begin
        it := LvVols.Items.Add;
        it.Caption := Name + ' ' + VolLabel + IfThen(Relevant, ' ★');
        it.SubItems.Add(FmtSize(Size));
        it.SubItems.Add(FmtSize(Free));
        if BlKnown then
          it.SubItems.Add(BlConversionText(BlConversion, BlPercent) + ' · ' + BlProtectionText(BlProtection) +
            IfThen(BlProtectors <> '', ' · ' + BlProtectors))
        else
          it.SubItems.Add(_('không rõ'));
        if not Res.VssOk then
          it.SubItems.Add(_('không rõ'))
        else if VssCount = 0 then
          it.SubItems.Add(_('không có'))
        else
          it.SubItems.Add(Format(_('%d bản · %s → %s · %s / %s'), [VssCount, FmtDate(VssOldest), FmtDate(VssNewest),
            FmtSize(VssUsed), IfThen(VssMax < 0, _('không giới hạn'), FmtSize(VssMax))]));
        s := QuotaStateText(QuotaState);
        if QuotaOver > 0 then
          s := s + Format(_(' · %d người dùng chạm / vượt'), [QuotaOver]);
        it.SubItems.Add(s);
      end;
    for i := 0 to High(Res.Fsrm) do
      with Res.Fsrm[i] do
      begin
        it := LvVols.Items.Add;
        it.Caption := 'FSRM: ' + Path;
        it.SubItems.Add(FmtSize(Size));
        it.SubItems.Add(FmtSize(Max(0, Size - Usage)));
        it.SubItems.Add('');
        it.SubItems.Add('');
        it.SubItems.Add(IfThen(Disabled, _('tắt'), IfThen(Soft, _('mềm (chỉ cảnh báo)'), _('cứng (chặn)'))) + ' · ' +
          FmtPct(IfThen(Size > 0, Usage * 100.0 / Size, 0)));
      end;
    for i := 0 to High(Res.Shares) do
      with Res.Shares[i] do
      begin
        it := LvShares.Items.Add;
        it.Caption := Name + IfThen(Covers, ' ★');
        it.SubItems.Add(Path);
        it.SubItems.Add(IfThen(Users > 0, IntToStr(Users)));
        it.Data := Pointer(PtrInt(i));
      end;
    // file đang mở
    FOpenDirs := Res.OpenByFolder;
    TsOpen.Caption := Format(_('File đang mở (%d)'), [Length(Res.OpenFiles)]);
    it := LvOpenDirs.Items.Add;
    it.Caption := _('(tất cả)');
    it.SubItems.Add(IntToStr(Length(Res.OpenFiles)));
    it.SubItems.Add('');
    it.SubItems.Add(IfThen(not Res.OpenOk, _('không đọc được – cần quyền quản trị trên máy chủ'),
      IfThen(Res.OpenOther > 0, Format(_('+ %d file ngoài phạm vi'), [Res.OpenOther]))));
    it.Data := Pointer(PtrInt(-1));
    for i := 0 to High(FOpenDirs) do
    begin
      it := LvOpenDirs.Items.Add;
      it.Caption := IfThen(FOpenDirs[i].Folder = '.', _('(thư mục gốc)'), FOpenDirs[i].Folder);
      it.SubItems.Add(IntToStr(FOpenDirs[i].Files));
      it.SubItems.Add(IfThen(FOpenDirs[i].Writes > 0, IntToStr(FOpenDirs[i].Writes)));
      it.SubItems.Add(FOpenDirs[i].UserList);
      it.Data := Pointer(PtrInt(i));
    end;
    TsSess.Caption := Format(_('Phiên SMB (%d)'), [Length(Res.Sessions)]);
    for i := 0 to High(Res.Sessions) do
      with Res.Sessions[i] do
      begin
        it := LvSess.Items.Add;
        it.Caption := Client;
        it.SubItems.Add(User + IfThen(Guest, ' – Guest'));
        it.SubItems.Add(IfThen(Opens >= 0, IntToStr(Opens)));
        it.SubItems.Add(DurText(Secs));
        it.SubItems.Add(DurText(IdleSecs));
      end;
    TsProcs.Caption := Format(_('Tiến trình khoá file (%d)'), [Length(Res.LockProcs)]);
    for i := 0 to High(Res.LockProcs) do
      with Res.LockProcs[i] do
      begin
        it := LvProcs.Items.Add;
        it.Caption := App;
        it.SubItems.Add(IntToStr(Pid));
        it.SubItems.Add(Service);
        it.SubItems.Add(LockAppTypeText(AppType));
      end;
    if (Res.Server <> '') and (Length(Res.LockProcs) = 0) then
    begin
      it := LvProcs.Items.Add;
      it.Caption := _('Chỉ kiểm tra được trên máy chứa thư mục (xem File đang mở để biết ai mở qua mạng)');
    end;
  finally
    LvNotes.Items.EndUpdate;
    LvVols.Items.EndUpdate;
    LvShares.Items.EndUpdate;
  end;
  for i := 0 to LvShares.Items.Count - 1 do
    if Res.Shares[PtrInt(LvShares.Items[i].Data)].Covers then
    begin
      LvShares.Items[i].Selected := True;
      ShareSelect(LvShares, LvShares.Items[i], True);
      Break;
    end;
  FillOpen('');
end;

procedure TVolPanel.FillOpen(const Folder: string);
var
  i: Integer;
  it: TListItem;
  rel, d: string;
begin
  LvOpen.Items.BeginUpdate;
  try
    LvOpen.Items.Clear;
    if Res = nil then
      Exit;
    for i := 0 to High(Res.OpenFiles) do
      with Res.OpenFiles[i] do
      begin
        rel := Res.OpenRel(Path);
        if Folder <> '' then
        begin
          d := Copy(rel, 1, Max(0, LastDelimiter('\', rel) - 1));
          if d = '' then
            d := '.';
          if not SameText(d, Folder) then
            Continue;
        end;
        it := LvOpen.Items.Add;
        it.Caption := rel;
        it.SubItems.Add(User);
        it.SubItems.Add(OpenPermText(Perms));
        it.SubItems.Add(IfThen(Locks > 0, IntToStr(Locks)));
      end;
  finally
    LvOpen.Items.EndUpdate;
  end;
end;

procedure TVolPanel.OpenDirSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
var
  k: PtrInt;
begin
  if not Selected or (Item = nil) or (Res = nil) then
    Exit;
  k := PtrInt(Item.Data);
  if (k >= 0) and (k <= High(FOpenDirs)) then
    FillOpen(FOpenDirs[k].Folder)
  else
    FillOpen('');
end;

procedure TVolPanel.ShareSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
var
  e: TEffRowArray;
  i: Integer;
  it: TListItem;
begin
  if not Selected or (Item = nil) or (Res = nil) then
    Exit;
  e := Res.Effective(PtrInt(Item.Data));
  LvEff.Items.BeginUpdate;
  try
    LvEff.Items.Clear;
    for i := 0 to High(e) do
    begin
      it := LvEff.Items.Add;
      it.Caption := e[i].Account;
      it.SubItems.Add(e[i].Share);
      it.SubItems.Add(e[i].Ntfs);
      it.SubItems.Add(e[i].Eff);
    end;
  finally
    LvEff.Items.EndUpdate;
  end;
end;

procedure TVolPanel.ExportBtnClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnExport.ClientToScreen(Point(0, BtnExport.Height));
  PopExport.PopUp(p.X, p.Y);
end;

procedure TVolPanel.ExportHtmlClick(Sender: TObject);
var
  fn: string;
begin
  if (Res = nil) or not AskSave(Self, FSettings, _('Xuất báo cáo ổ đĩa & chia sẻ'), _('Trang HTML|*.html'), 'html',
    _('ODia') + '_' + RootTag(Res.Root) + '_' + FormatDateTime('yyyymmdd-hhnn', Res.When), fn) then
    Exit;
  WriteVolHtml(Res, fn);
  if FSettings.OpenAfter then
    ShellOpen(fn);
end;

procedure TVolPanel.ExportCsvClick(Sender: TObject);
var
  fn: string;
begin
  if (Res = nil) or not AskSave(Self, FSettings, _('Xuất ổ đĩa & chia sẻ'), _('CSV (Excel)|*.csv'), 'csv',
    _('ODia') + '_' + RootTag(Res.Root) + '_' + FormatDateTime('yyyymmdd-hhnn', Res.When), fn) then
    Exit;
  WriteVolCsv(Res, fn);
  if FSettings.OpenAfter then
    ShellOpen(fn);
end;

end.
