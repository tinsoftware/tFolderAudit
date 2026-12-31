{ tFolderAudit – Công cụ › Sắp xếp file theo quy tắc.
  Bộ quy tắc đã lưu (trái) · thư mục cần sắp xếp + danh sách quy tắc NẾU – VÀ / HOẶC – THÌ · Chạy thử = kế hoạch,
  Chạy = hỏi lại rồi làm · nhật ký + hoàn tác · lịch (Task Scheduler) · theo dõi thư mục chạy nền (khay hệ thống). }
unit tfa_orgpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, CheckLst, Graphics, Dialogs, Forms, Menus, Clipbrd,
  laz.VirtualTrees, tfa_profiles, tfa_ui, tfa_organize;

type
  TOrgThread = class(TThread)
  protected
    procedure Execute; override;
  public
    OSet: TOrgSet;
    Plan: TOrgPlan;
    RunMode: Boolean;
    Stats: TOrgRunStats;
    Cancel: Boolean;
    Err: string;                    // ngoại lệ trong luồng (trước đây mất im lặng)
    PDone, PTotal: Integer;
    procedure Prog(Done, Total: Integer; const Path: string; var ACancel: Boolean);
  end;

  { TOrgPanel }

  TOrgPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FThread: TOrgThread;
    FOld: TOrgThread;
    FPlan: TOrgPlan;
    FPlanSig: string;
    FRows: array of Integer;
    FRules: TOrgRules;
    FWatchers: TList;
    FLastLog: string;
    FPendingRun: Boolean;
    FLoading: Boolean;
    Side, Body, Form1, InfoBar, Note: TPanel;
    LbSets: TListBox;
    BtnNew, BtnDel, BtnSched: TTfaButton;
    EdName, EdFolders: TEdit;
    CbConflict: TComboBox;
    ChkRecurse, ChkEmpty, ChkAutoStart, ChkHideKeep: TCheckBox;
    LblName, LblConflict, LblFolders, LblRules, LblWatch, LblInfo: TLabel;
    LbRules: TCheckListBox;
    BtnFolder, BtnAdd, BtnEdit, BtnRDel, BtnUp, BtnDown, BtnPreset: TTfaButton;
    BtnWatch, BtnSave, BtnPlan, BtnRun, BtnStop, BtnUndo, BtnLog, BtnExport: TTfaButton;
    PopPreset: TPopupMenu;
    Prog: TProgressBar;
    Tree: TLazVirtualStringTree;
    PopTree: TPopupMenu;
    Timer: TTimer;
    procedure BuildUI;
    procedure LayoutForm(Sender: TObject);
    procedure LayoutSide(Sender: TObject);
    procedure LayoutInfo(Sender: TObject);
    function ReadSet: TOrgSet;
    procedure ShowSet(const S: TOrgSet);
    function SetSig(const S: TOrgSet): string;
    procedure RefreshSets;
    procedure RefreshRules;
    procedure SetClick(Sender: TObject);
    procedure NewClick(Sender: TObject);
    procedure DelClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure SchedClick(Sender: TObject);
    procedure FolderClick(Sender: TObject);
    procedure RuleAddClick(Sender: TObject);
    procedure RuleEditClick(Sender: TObject);
    procedure RuleDelClick(Sender: TObject);
    procedure RuleUpClick(Sender: TObject);
    procedure RuleDownClick(Sender: TObject);
    procedure RuleCheck(Sender: TObject; Index: Integer);
    procedure PresetClick(Sender: TObject);
    procedure PresetItemClick(Sender: TObject);
    procedure WatchClick(Sender: TObject);
    procedure AutoStartClick(Sender: TObject);
    procedure PlanClick(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure UndoClick(Sender: TObject);
    procedure LogClick(Sender: TObject);
    procedure ExportClick(Sender: TObject);
    procedure HideKeepClick(Sender: TObject);
    procedure StartThread(ARun: Boolean);
    procedure ThreadDone(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure FillRows;
    procedure TakeParked;
    procedure PendingRunAsync(Data: PtrInt);
    procedure UpdateInfo;
    procedure UpdateButtons;
    procedure UpdateWatchUI;
    function ConfirmRun: Boolean;
    function ItemOf(Node: PVirtualNode): Integer;
    procedure TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      TextType: TVSTTextType; var CellText: String);
    procedure TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType);
    procedure TreeDblClick(Sender: TObject);
    procedure MiRevealSrc(Sender: TObject);
    procedure MiRevealDst(Sender: TObject);
    procedure MiCopyPath(Sender: TObject);
    function FindWatcher(const AName: string): TOrgWatcher;
    procedure WatchBatch(const ASetName: string; const Stats: TOrgRunStats; NActions: Integer);
    procedure DoWatchChange;
  public
    OnWatchChange: TNotifyEvent;     // số thư mục đang theo dõi đổi → cửa sổ chính bật / tắt biểu tượng khay
    OnWatchBatch: TOrgBatchEvent;    // theo dõi vừa sắp xếp xong một lượt (thông báo khay)
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Activated;
    procedure StopAndWait;
    function Busy: Boolean;
    { bật lại theo dõi cho các bộ quy tắc đã đánh dấu (khi mở app) }
    procedure StartSavedWatchers;
    function StartWatch(const AName: string): Boolean;
    procedure StopWatch(const AName: string; Persist: Boolean);
    procedure StopAllWatchers(Persist: Boolean);
    function WatchCount: Integer;
    function WatchSummary: string;
    procedure DemoPlan(const Folder: string; Preset: Integer);
  end;

{ khởi động cùng Windows (HKCU\…\Run) – mở thu nhỏ ở khay để theo dõi thư mục }
function OrgAutoStartEnabled: Boolean;
procedure SetOrgAutoStart(On: Boolean);

implementation

uses tfa_jobs, tfa_jobsform,
  Math, StrUtils, tfa_fmt, tfa_sys, tfa_pro, tfa_proform, tfa_i18n, tfa_copy, tfa_report
  {$IFDEF WINDOWS}, Registry{$ENDIF}, tfa_services;

type
  { giữ khi dựng lại cửa sổ chính (tfa_services): lần chạy thử / chạy thật đang chạy, kế hoạch đang xem, bộ quy tắc đang
    soạn (chưa lưu) và các thư mục đang theo dõi (luồng TOrgWatcher chạy tiếp, không bỏ lỡ file mới) }
  TOrgPark = class(TSvcThreadPark)
    Plan: TOrgPlan;
    PlanSig, LastLog: string;
    PendingRun: Boolean;
    Cur: TOrgSet;
    Watchers: TList;
    procedure StopThread; override;
    destructor Destroy; override;
  end;

const
  PARK_ORG = 'orgpanel';  {noi18n}

procedure TOrgPark.StopThread;
begin
  TOrgThread(Th).Cancel := True;
end;

destructor TOrgPark.Destroy;
var
  i: Integer;
  w: TOrgWatcher;
begin
  if Th <> nil then
  begin
    StopThread;
    Th.WaitFor;
    if not TOrgThread(Th).RunMode then
      TOrgThread(Th).Plan.Free;
  end;
  inherited Destroy;
  Plan.Free;
  if Watchers <> nil then
  begin
    // không panel nào nhận (lỗi giữa chừng) – dừng theo dõi, giữ đánh dấu để lần mở sau tự theo dõi lại
    for i := Watchers.Count - 1 downto 0 do
    begin
      w := TOrgWatcher(Watchers[i]);
      w.Terminate;
      w.WaitFor;
      w.Free;
    end;
    Watchers.Free;
  end;
end;


const
  COL_RULE = 0;
  COL_ACT = 1;
  COL_SRC = 2;
  COL_DST = 3;
  COL_SIZE = 4;
  COL_TIME = 5;
  COL_RES = 6;
  RUN_KEY = 'Software\Microsoft\Windows\CurrentVersion\Run';
  RUN_VALUE = 'tFolderAudit (theo dõi thư mục)';

function OrgAutoStartEnabled: Boolean;
{$IFDEF WINDOWS}
var
  r: TRegistry;
{$ENDIF}
begin
  Result := False;
  {$IFDEF WINDOWS}
  r := TRegistry.Create(KEY_READ);
  try
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKeyReadOnly(RUN_KEY) then
      Result := r.ValueExists(RUN_VALUE);
  finally
    r.Free;
  end;
  {$ENDIF}
end;

procedure SetOrgAutoStart(On: Boolean);
{$IFDEF WINDOWS}
var
  r: TRegistry;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  r := TRegistry.Create;
  try
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKey(RUN_KEY, True) then
    begin
      if On then
        r.WriteString(RUN_VALUE, '"' + ParamStr(0) + '" --tray')
      else if r.ValueExists(RUN_VALUE) then
        r.DeleteValue(RUN_VALUE);
    end;
  finally
    r.Free;
  end;
  {$ENDIF}
end;

function ActColor(A: TOrgAction; K: TOrgKind): TColor;
begin
  if K = okConflict then
    Exit(HexToColor('#94A3B8'));
  case A of
    oaMove, oaRename: Result := HexToColor('#1D4ED8');
    oaCopy: Result := HexToColor('#0F766E');
    oaQuarantine, oaRecycle: Result := HexToColor('#BE185D');
  else
    Result := HexToColor('#94A3B8');
  end;
end;

{ ---------- luồng ---------- }

procedure TOrgThread.Prog(Done, Total: Integer; const Path: string; var ACancel: Boolean);
begin
  PDone := Done;
  PTotal := Total;
  if Cancel then
    ACancel := True;
end;

procedure TOrgThread.Execute;
begin
  try
    if RunMode then
      Stats := RunOrgPlan(Plan, @Prog)
    else
      Plan := BuildOrgPlan(OSet, @Prog);
  except
    on E: Exception do
      Err := E.Message;
  end;
end;

{ ---------- tiện ích ---------- }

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
    Result.FitWidth
  else
    Result.IconOnly := True;
end;

function MkChk(AParent: TWinControl; const Cap: string): TCheckBox;
begin
  Result := TCheckBox.Create(AParent);
  Result.Parent := AParent;
  Result.Caption := Cap;
  Result.ShowHint := True;
end;

function TextW(const S: string; Head: Boolean = False): Integer;
var
  b: TBitmap;
begin
  b := TBitmap.Create;
  try
    if Head then
    begin
      b.Canvas.Font.Name := UIFontHead;
      b.Canvas.Font.Style := [fsBold];
    end
    else
      b.Canvas.Font.Name := UIFontBody;
    b.Canvas.Font.Size := FS(9);
    Result := b.Canvas.TextWidth(S);
  finally
    b.Free;
  end;
end;

function SplitFolders(const T: string): TStringArray;
var
  parts: TStringArray;
  i: Integer;
  x: string;
begin
  Result := nil;
  parts := T.Split(['|']);
  for i := 0 to High(parts) do
  begin
    x := Trim(parts[i]);
    if x <> '' then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := x;
    end;
  end;
end;

{ ---------- hộp thoại sửa quy tắc ---------- }

type
  TCondRow = record
    CbField, CbOp, CbVal: TComboBox;
    BtnX: TTfaButton;
  end;

  TRuleDlg = class(TForm)
  private
    EdName, EdTarget: TEdit;
    ChkOn: TCheckBox;
    RbAll, RbAny: TRadioButton;
    Box: TScrollBox;
    Rows: array of TCondRow;
    BtnAddCond, BtnBrowse: TTfaButton;
    CbAction: TComboBox;
    LblTarget, LblTokens, LblPreview: TLabel;
    procedure AddRow(const C: TOrgCond);
    procedure LayoutRows;
    procedure FieldChange(Sender: TObject);
    procedure ValuesFor(Row: Integer; const Keep: string);
    procedure XClick(Sender: TObject);
    procedure AddCondClick(Sender: TObject);
    procedure ActionChange(Sender: TObject);
    procedure BrowseClick(Sender: TObject);
    procedure AnyChange(Sender: TObject);
    procedure OkClick(Sender: TObject);
    function ReadCond(Row: Integer): TOrgCond;
  public
    Rule: TOrgRule;
    BaseFolder: string;
    constructor CreateDlg(AOwner: TComponent; const R: TOrgRule; const ABase: string);
  end;

constructor TRuleDlg.CreateDlg(AOwner: TComponent; const R: TOrgRule; const ABase: string);
var
  y, i: Integer;
  l: TLabel;
  a: TOrgAction;
  b: TButton;
begin
  inherited CreateNew(AOwner, 1);
  Rule := R;
  BaseFolder := ABase;
  Caption := _('Quy tắc sắp xếp');
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  ClientWidth := S(720);
  y := S(12);
  l := MkLbl(Self, _('Tên quy tắc'));
  l.SetBounds(S(14), y + S(4), S(110), S(20));
  EdName := TEdit.Create(Self);
  EdName.Parent := Self;
  EdName.SetBounds(S(130), y, S(400), S(28));
  EdName.Text := R.Name;
  EdName.TextHint := _('VD Hoá đơn PDF');
  ChkOn := MkChk(Self, _('Đang bật'));
  ChkOn.SetBounds(S(550), y + S(3), S(150), S(22));
  ChkOn.Checked := R.Enabled;
  Inc(y, S(40));
  l := MkLbl(Self, _('NẾU'));
  l.Font.Color := HexToColor('#1D4ED8');
  l.SetBounds(S(14), y + S(2), S(60), S(20));
  RbAll := TRadioButton.Create(Self);
  RbAll.Parent := Self;
  RbAll.Caption := _('thoả TẤT CẢ điều kiện (VÀ)');
  RbAll.SetBounds(S(130), y, S(260), S(22));
  RbAny := TRadioButton.Create(Self);
  RbAny.Parent := Self;
  RbAny.Caption := _('thoả MỘT trong các điều kiện (HOẶC)');
  RbAny.SetBounds(S(400), y, S(300), S(22));
  RbAll.Checked := R.MatchAll;
  RbAny.Checked := not R.MatchAll;
  RbAll.OnChange := @AnyChange;
  Inc(y, S(30));
  Box := TScrollBox.Create(Self);
  Box.Parent := Self;
  Box.SetBounds(S(14), y, S(692), S(190));
  Box.BorderStyle := bsSingle;
  Box.Color := HexToColor('#F8FAFC');
  Box.HorzScrollBar.Visible := False;
  for i := 0 to High(R.Conds) do
    AddRow(R.Conds[i]);
  Inc(y, S(196));
  BtnAddCond := MkBtn(Self, bkLight, _('Thêm điều kiện'), 'plus', @AddCondClick);
  BtnAddCond.SetBounds(S(14), y, BtnAddCond.Width, S(28));
  l := TLabel.Create(Self);
  l.Parent := Self;
  l.Font.Color := ClrMuted;
  l.Caption := _('Không có điều kiện = mọi file.');
  l.SetBounds(BtnAddCond.Left + BtnAddCond.Width + S(12), y + S(6), S(400), S(20));
  Inc(y, S(44));
  l := MkLbl(Self, _('THÌ'));
  l.Font.Color := HexToColor('#B45309');
  l.SetBounds(S(14), y + S(4), S(60), S(20));
  CbAction := TComboBox.Create(Self);
  CbAction.Parent := Self;
  CbAction.Style := csDropDownList;
  for a := Low(TOrgAction) to High(TOrgAction) do
    CbAction.Items.Add(OrgActionName(a));
  CbAction.ItemIndex := Ord(R.Action);
  CbAction.SetBounds(S(130), y, S(250), S(28));
  CbAction.OnChange := @ActionChange;
  Inc(y, S(38));
  LblTarget := MkLbl(Self, _('Thư mục'));
  LblTarget.SetBounds(S(14), y + S(4), S(110), S(20));
  EdTarget := TEdit.Create(Self);
  EdTarget.Parent := Self;
  EdTarget.SetBounds(S(130), y, S(536), S(28));
  EdTarget.Text := R.Target;
  EdTarget.OnChange := @AnyChange;
  BtnBrowse := MkBtn(Self, bkLight, '', 'folder-open', @BrowseClick);
  BtnBrowse.SetBounds(S(674), y, S(32), S(28));
  BtnBrowse.Hint := _('Chọn thư mục đích');
  Inc(y, S(34));
  LblTokens := TLabel.Create(Self);
  LblTokens.Parent := Self;
  LblTokens.WordWrap := True;
  LblTokens.AutoSize := False;
  LblTokens.Font.Color := ClrMuted;
  LblTokens.Caption := OrgTokensHint;
  LblTokens.SetBounds(S(130), y, S(576), S(36));
  Inc(y, S(40));
  LblPreview := TLabel.Create(Self);
  LblPreview.Parent := Self;
  LblPreview.WordWrap := True;
  LblPreview.AutoSize := False;
  LblPreview.Font.Color := HexToColor('#1D4ED8');
  LblPreview.SetBounds(S(130), y, S(576), S(36));
  Inc(y, S(46));
  b := TButton.Create(Self);
  b.Parent := Self;
  b.Caption := 'OK';
  b.Default := True;
  b.OnClick := @OkClick;
  b.SetBounds(S(520), y, S(90), S(30));
  b := TButton.Create(Self);
  b.Parent := Self;
  b.Caption := _('Huỷ');
  b.Cancel := True;
  b.ModalResult := mrCancel;
  b.SetBounds(S(616), y, S(90), S(30));
  ClientHeight := y + S(44);
  ActionChange(nil);
end;

procedure TRuleDlg.AddRow(const C: TOrgCond);
var
  i: Integer;
  f: TOrgField;
begin
  i := Length(Rows);
  SetLength(Rows, i + 1);
  with Rows[i] do
  begin
    CbField := TComboBox.Create(Self);
    CbField.Parent := Box;
    CbField.Style := csDropDownList;
    for f := Low(TOrgField) to High(TOrgField) do
      CbField.Items.Add(OrgFieldName(f));
    CbField.ItemIndex := Ord(C.Field);
    CbField.Tag := i;
    CbField.OnChange := @FieldChange;
    CbOp := TComboBox.Create(Self);
    CbOp.Parent := Box;
    CbOp.Style := csDropDownList;
    CbOp.OnChange := @AnyChange;
    CbVal := TComboBox.Create(Self);
    CbVal.Parent := Box;
    CbVal.OnChange := @AnyChange;
    BtnX := MkBtn(Box, bkLight, '', 'x', @XClick);
    BtnX.Hint := _('Bỏ điều kiện này');
    BtnX.Tag := i;
  end;
  ValuesFor(i, C.Value);
  for i := 0 to Rows[High(Rows)].CbOp.Items.Count - 1 do
    if PtrInt(Rows[High(Rows)].CbOp.Items.Objects[i]) = Ord(C.Op) then
      Rows[High(Rows)].CbOp.ItemIndex := i;
  LayoutRows;
end;

procedure TRuleDlg.ValuesFor(Row: Integer; const Keep: string);
var
  f: TOrgField;
  o: TOrgOp;
  k, oldOp: Integer;
begin
  with Rows[Row] do
  begin
    f := TOrgField(Max(0, CbField.ItemIndex));
    oldOp := -1;
    if CbOp.ItemIndex >= 0 then
      oldOp := PtrInt(CbOp.Items.Objects[CbOp.ItemIndex]);
    CbOp.Items.Clear;
    for o := Low(TOrgOp) to High(TOrgOp) do
      if o in OrgOpsFor(f) then
        CbOp.Items.AddObject(OrgOpName(f, o), TObject(PtrInt(Ord(o))));
    CbOp.ItemIndex := 0;
    for k := 0 to CbOp.Items.Count - 1 do
      if PtrInt(CbOp.Items.Objects[k]) = oldOp then
        CbOp.ItemIndex := k;
    CbVal.Items.Clear;
    if f = ofCategory then
    begin
      CbVal.Style := csDropDownList;
      for k := 0 to CatCount - 1 do
        CbVal.Items.Add(CatName(k));
      CbVal.ItemIndex := EnsureRange(StrToIntDef(Keep, 0), 0, CatCount - 1);
      Exit;
    end;
    CbVal.Style := csDropDown;
    case f of
      ofName: CbVal.Items.CommaText := '"*.tmp","~$*","Scan_*","*hoa don*;*invoice*"';
      ofExt: CbVal.Items.CommaText := '"pdf","docx;xlsx;pptx","jpg;jpeg;png;heic","zip;rar;7z","mp4;mov"';
      ofSize: CbVal.Items.CommaText := '"1 MB","10 MB","100 MB","1 GB"';
      ofModAge, ofCreAge: CbVal.Items.CommaText := '7,30,90,180,365,730';
      ofPath: CbVal.Items.Clear;
      ofAttr: CbVal.Items.CommaText := 'H,R,S,A';
    end;
    if (Keep <> '') or (CbVal.Text = '') then
      CbVal.Text := Keep;
  end;
end;

procedure TRuleDlg.LayoutRows;
var
  i, y: Integer;
begin
  y := S(6);
  for i := 0 to High(Rows) do
    with Rows[i] do
    begin
      CbField.SetBounds(S(6), y, S(150), S(28));
      CbOp.SetBounds(S(162), y, S(170), S(28));
      CbVal.SetBounds(S(338), y, S(300), S(28));
      BtnX.SetBounds(S(644), y, S(28), S(28));
      CbField.Tag := i;
      BtnX.Tag := i;
      Inc(y, S(34));
    end;
end;

procedure TRuleDlg.FieldChange(Sender: TObject);
begin
  ValuesFor(TComboBox(Sender).Tag, '');
  AnyChange(nil);
end;

procedure TRuleDlg.XClick(Sender: TObject);
var
  i, k: Integer;
begin
  k := TTfaButton(Sender).Tag;
  if (k < 0) or (k > High(Rows)) then
    Exit;
  with Rows[k] do
  begin
    CbField.Free;
    CbOp.Free;
    CbVal.Free;
    BtnX.Visible := False;
    Application.ReleaseComponent(BtnX);
  end;
  for i := k to High(Rows) - 1 do
    Rows[i] := Rows[i + 1];
  SetLength(Rows, Length(Rows) - 1);
  LayoutRows;
  AnyChange(nil);
end;

procedure TRuleDlg.AddCondClick(Sender: TObject);
var
  c: TOrgCond;
begin
  c := Default(TOrgCond);
  c.Field := ofName;
  AddRow(c);
  Box.VertScrollBar.Position := Box.VertScrollBar.Range;
  AnyChange(nil);
end;

procedure TRuleDlg.ActionChange(Sender: TObject);
var
  a: TOrgAction;
begin
  a := TOrgAction(Max(0, CbAction.ItemIndex));
  EdTarget.Visible := a in [oaMove, oaCopy, oaRename];
  LblTarget.Visible := EdTarget.Visible;
  LblTokens.Visible := EdTarget.Visible;
  BtnBrowse.Visible := a in [oaMove, oaCopy];
  if a = oaRename then
  begin
    LblTarget.Caption := _('Tên mới');
    EdTarget.TextHint := '{date} {name}';
  end
  else
  begin
    LblTarget.Caption := _('Thư mục');
    EdTarget.TextHint := _('VD Tài liệu\{year} hoặc D:\Lưu trữ\{category} – tương đối = trong thư mục đang sắp xếp');
  end;
  AnyChange(nil);
end;

procedure TRuleDlg.BrowseClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    if DirectoryExists(BaseFolder) then
      d.InitialDir := BaseFolder;
    if d.Execute then
      EdTarget.Text := d.FileName;
  finally
    d.Free;
  end;
end;

function TRuleDlg.ReadCond(Row: Integer): TOrgCond;
begin
  with Rows[Row] do
  begin
    Result.Field := TOrgField(Max(0, CbField.ItemIndex));
    Result.Op := ooIs;
    if CbOp.ItemIndex >= 0 then
      Result.Op := TOrgOp(PtrInt(CbOp.Items.Objects[CbOp.ItemIndex]));
    if Result.Field = ofCategory then
      Result.Value := IntToStr(Max(0, CbVal.ItemIndex))
    else
      Result.Value := Trim(CbVal.Text);
  end;
end;

procedure TRuleDlg.AnyChange(Sender: TObject);
var
  a: TOrgAction;
  ex, t: string;
begin
  if (CbAction = nil) or (LblPreview = nil) then
    Exit;
  a := TOrgAction(Max(0, CbAction.ItemIndex));
  ex := IncludeTrailingPathDelimiter(IfThen(BaseFolder <> '', BaseFolder, _('Thư mục'))) + 'Bao cao quy 3.pdf';
  case a of
    oaMove, oaCopy:
      begin
        t := OrgExpand(EdTarget.Text, ex, Now);
        if not ((Length(t) > 1) and ((t[1] = PathDelim) or (t[2] = ':'))) then
          t := IncludeTrailingPathDelimiter(ExtractFileDir(ex)) + t;
        LblPreview.Caption := _('VD: ') + ExtractFileName(ex) + '  →  ' + IncludeTrailingPathDelimiter(SetDirSeparators(t)) +
          ExtractFileName(ex);
      end;
    oaRename:
      LblPreview.Caption := _('VD: ') + ExtractFileName(ex) + '  →  ' + OrgExpand(EdTarget.Text, ex, Now) + '.pdf';
    oaQuarantine:
      LblPreview.Caption := _('File được dời vào thư mục cách ly tFolderAudit-CachLy (hoàn tác được).');
    oaRecycle:
      LblPreview.Caption := _('File vào Thùng rác của Windows (khôi phục từ Thùng rác).');
  else
    LblPreview.Caption := _('File khớp quy tắc này được giữ nguyên – dùng làm ngoại lệ, đặt TRƯỚC các quy tắc khác.');
  end;
end;

procedure TRuleDlg.OkClick(Sender: TObject);
var
  i: Integer;
  e: string;
begin
  Rule.Name := Trim(EdName.Text);
  Rule.Enabled := ChkOn.Checked;
  Rule.MatchAll := RbAll.Checked;
  SetLength(Rule.Conds, Length(Rows));
  for i := 0 to High(Rows) do
    Rule.Conds[i] := ReadCond(i);
  Rule.Action := TOrgAction(Max(0, CbAction.ItemIndex));
  Rule.Target := Trim(EdTarget.Text);
  if not (Rule.Action in [oaMove, oaCopy, oaRename]) then
    Rule.Target := '';
  e := OrgRuleProblem(Rule);
  if e <> '' then
  begin
    MessageDlg(_('Quy tắc sắp xếp'), e, mtWarning, [mbOK], 0);
    Exit;
  end;
  ModalResult := mrOk;
end;

function EditRule(AOwner: TComponent; var R: TOrgRule; const Base: string): Boolean;
var
  d: TRuleDlg;
begin
  d := TRuleDlg.CreateDlg(AOwner, R, Base);
  try
    Result := d.ShowModal = mrOk;
    if Result then
      R := d.Rule;
  finally
    d.Free;
  end;
end;

{ ---------- panel ---------- }

constructor TOrgPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  FWatchers := TList.Create;
  BuildUI;
  Timer := TTimer.Create(Self);
  Timer.Enabled := False;
  Timer.Interval := 200;
  Timer.OnTimer := @TimerTick;
  RefreshSets;
  ShowSet(DefaultOrgSet);
  UpdateInfo;
  UpdateButtons;
  TakeParked;
end;

{ dựng lại cửa sổ chính: nhận lần chạy / kế hoạch / bộ quy tắc đang soạn / thư mục đang theo dõi }
procedure TOrgPanel.TakeParked;
var
  pk: TOrgPark;
  done: Boolean;
  i: Integer;
begin
  pk := TOrgPark(SvcTake(PARK_ORG));
  if pk = nil then
    Exit;
  try
    if pk.Watchers <> nil then
    begin
      for i := 0 to pk.Watchers.Count - 1 do
      begin
        TOrgWatcher(pk.Watchers[i]).OnBatch := @WatchBatch;
        FWatchers.Add(pk.Watchers[i]);
      end;
      FreeAndNil(pk.Watchers);
    end;
    FPlan := pk.Plan;
    pk.Plan := nil;
    FPlanSig := pk.PlanSig;
    FLastLog := pk.LastLog;
    FPendingRun := pk.PendingRun;
    ShowSet(pk.Cur);
    FThread := TOrgThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  RefreshSets;
  FillRows;
  UpdateInfo;
  if FThread <> nil then
  begin
    Prog.Visible := True;
    LayoutInfo(nil);
    Timer.Enabled := True;
    TimerTick(nil);
    if done then
      ThreadDone(FThread);
  end;
  UpdateButtons;
  UpdateWatchUI;  if FPendingRun and (FThread = nil) then
    Application.QueueAsyncCall(@PendingRunAsync, 0);
end;

{ chạy thử xong (bấm Chạy khi chưa có kế hoạch) → hỏi rồi chạy thật }
procedure TOrgPanel.PendingRunAsync(Data: PtrInt);
begin
  if not FPendingRun or Busy then
    Exit;
  FPendingRun := False;
  if ConfirmRun then
    StartThread(True);
end;

destructor TOrgPanel.Destroy;
var
  pk: TOrgPark;
  i: Integer;
begin
  Application.RemoveAsyncCalls(Self);
  if SvcRebuilding then
  begin
    pk := TOrgPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    if Tree <> nil then
      Tree.Clear;
    pk.Plan := FPlan;
    FPlan := nil;
    FRows := nil;
    pk.PlanSig := FPlanSig;
    pk.LastLog := FLastLog;
    pk.PendingRun := FPendingRun;
    pk.Cur := ReadSet;
    pk.Watchers := TList.Create;
    for i := 0 to FWatchers.Count - 1 do
    begin
      TOrgWatcher(FWatchers[i]).OnBatch := nil;   // DoBatch (luồng giao diện) kiểm tra Assigned
      pk.Watchers.Add(FWatchers[i]);
    end;
    FWatchers.Clear;
    SvcPark(PARK_ORG, pk);
  end;
  StopAndWait;
  StopAllWatchers(False);
  FWatchers.Free;
  FOld.Free;
  FPlan.Free;
  inherited Destroy;
end;

procedure TOrgPanel.BuildUI;
var
  lh: TLabel;
  i: Integer;
  mi: TMenuItem;

  procedure AddCol(const Cap: string; W: Integer; Right: Boolean);
  begin
    with Tree.Header.Columns.Add do
    begin
      Text := Cap;
      Width := W;
      if Right then
        Alignment := taRightJustify;
    end;
  end;

  procedure NewMi(const Cap, AIcon: string; AClick: TNotifyEvent);
  begin
    mi := TMenuItem.Create(PopTree);
    mi.Caption := Cap;
    mi.OnClick := AClick;
    mi.ImageIndex := AddIconToList(PopTree.Images, AIcon, 'D');
    PopTree.Items.Add(mi);
  end;

begin
  // ---- bên trái: bộ quy tắc ----
  Side := TPanel.Create(Self);
  Side.Parent := Self;
  Side.Align := alLeft;
  Side.Width := S(200);
  Side.BevelOuter := bvNone;
  Side.Color := HexToColor('#F8FAFC');
  Side.OnResize := @LayoutSide;
  lh := MkLbl(Side, _('Bộ quy tắc'));
  lh.Tag := 1;
  LbSets := TListBox.Create(Self);
  LbSets.Parent := Side;
  LbSets.OnClick := @SetClick;
  LbSets.ShowHint := True;
  LbSets.Hint := _('● = đang theo dõi thư mục');
  BtnNew := MkBtn(Side, bkLight, _('Mới'), 'plus', @NewClick);
  BtnDel := MkBtn(Side, bkLight, '', 'trash-2', @DelClick);
  BtnDel.Hint := _('Xoá bộ quy tắc (không đụng tới file)');
  BtnSched := MkBtn(Side, bkLight, _('Lịch…') + ProSuffix, 'calendar-clock', @SchedClick);
  BtnSched.Hint := _('Chạy bộ quy tắc theo lịch (Windows Task Scheduler, chạy bản dòng lệnh)');
  with TSplitter.Create(Self) do
  begin
    Parent := Self;
    Align := alLeft;
    Left := Side.Width;
    Width := S(5);
  end;

  Body := TPanel.Create(Self);
  Body.Parent := Self;
  Body.Align := alClient;
  Body.BevelOuter := bvNone;
  Body.Color := clWhite;

  // ---- biểu mẫu ----
  Form1 := TPanel.Create(Self);
  Form1.Parent := Body;
  Form1.Align := alTop;
  Form1.Height := S(330);
  Form1.BevelOuter := bvNone;
  Form1.Color := clWhite;
  Form1.OnResize := @LayoutForm;
  LblName := MkLbl(Form1, _('Tên'));
  EdName := TEdit.Create(Self);
  EdName.Parent := Form1;
  EdName.TextHint := _('VD Dọn Downloads');
  LblConflict := MkLbl(Form1, _('Trùng tên'));
  CbConflict := TComboBox.Create(Self);
  CbConflict.Parent := Form1;
  CbConflict.Style := csDropDownList;
  CbConflict.Items.Add(OrgConflictName(ocSkip));
  CbConflict.Items.Add(OrgConflictName(ocRename));
  CbConflict.Items.Add(OrgConflictName(ocReplace));
  CbConflict.ItemIndex := 1;
  LblFolders := MkLbl(Form1, _('Thư mục'));
  EdFolders := TEdit.Create(Self);
  EdFolders.Parent := Form1;
  EdFolders.TextHint := _('thư mục cần sắp xếp – VD C:\Users\…\Downloads; nhiều thư mục ngăn cách bằng |');
  BtnFolder := MkBtn(Form1, bkLight, '', 'folder-plus', @FolderClick);
  BtnFolder.Hint := _('Thêm thư mục');
  ChkRecurse := MkChk(Form1, _('Gồm cả thư mục con'));
  ChkRecurse.Hint := _('Tắt: chỉ file nằm ngay trong thư mục (an toàn cho Downloads, Desktop). Bật: xét cả các thư mục con.');
  ChkEmpty := MkChk(Form1, _('Xoá thư mục con đã rỗng sau khi dời'));
  LblRules := MkLbl(Form1, _('Quy tắc – xét từ trên xuống, mỗi file theo quy tắc khớp ĐẦU TIÊN'));
  LbRules := TCheckListBox.Create(Self);
  LbRules.Parent := Form1;
  LbRules.OnClickCheck := nil;
  LbRules.OnItemClick := @RuleCheck;
  LbRules.OnDblClick := @RuleEditClick;
  LbRules.ShowHint := True;
  LbRules.Hint := _('Tích = quy tắc đang bật · bấm đúp để sửa');
  BtnAdd := MkBtn(Form1, bkLight, _('Thêm…'), 'plus', @RuleAddClick);
  BtnEdit := MkBtn(Form1, bkLight, _('Sửa…'), 'pencil', @RuleEditClick);
  BtnRDel := MkBtn(Form1, bkLight, '', 'trash-2', @RuleDelClick);
  BtnRDel.Hint := _('Xoá quy tắc');
  BtnUp := MkBtn(Form1, bkLight, '', 'arrow-up', @RuleUpClick);
  BtnUp.Hint := _('Lên trên (xét trước)');
  BtnDown := MkBtn(Form1, bkLight, '', 'arrow-down', @RuleDownClick);
  BtnDown.Hint := _('Xuống dưới');
  BtnPreset := MkBtn(Form1, bkLight, _('Mẫu…'), 'list-checks', @PresetClick);
  BtnPreset.Hint := _('Thêm quy tắc dựng sẵn');
  PopPreset := TPopupMenu.Create(Self);
  for i := 0 to OrgPresetCount - 1 do
  begin
    mi := TMenuItem.Create(PopPreset);
    mi.Caption := OrgPresetName(i);
    mi.Tag := i;
    mi.OnClick := @PresetItemClick;
    PopPreset.Items.Add(mi);
  end;
  BtnWatch := MkBtn(Form1, bkLight, _('Theo dõi thư mục') + ProSuffix, 'eye', @WatchClick);
  BtnWatch.Hint := _('Chạy nền: có file mới / đổi là tự sắp xếp theo bộ quy tắc ĐÃ LƯU (ghi nhật ký, hoàn tác được). ') +
    _('Đóng cửa sổ thì app thu nhỏ xuống khay hệ thống và tiếp tục theo dõi.');
  LblWatch := TLabel.Create(Self);
  LblWatch.Parent := Form1;
  LblWatch.ShowAccelChar := False;
  LblWatch.Font.Color := HexToColor('#15803D');
  ChkAutoStart := MkChk(Form1, _('Khởi động cùng Windows (theo dõi ở khay)'));
  ChkAutoStart.Checked := OrgAutoStartEnabled;
  ChkAutoStart.OnChange := @AutoStartClick;
  {$IFNDEF WINDOWS}
  ChkAutoStart.Visible := False;
  {$ENDIF}
  BtnSave := MkBtn(Form1, bkLight, _('Lưu'), 'save', @SaveClick);
  BtnPlan := MkBtn(Form1, bkPrimary, _('Chạy thử'), 'scan-search', @PlanClick);
  BtnPlan.Hint := _('Lập kế hoạch: liệt kê file sẽ được sắp xếp và đi đâu – CHƯA thay đổi gì');
  BtnRun := MkBtn(Form1, bkWarn, _('Chạy…'), 'play', @RunClick);
  BtnRun.Hint := _('Làm theo kế hoạch (chạy thử trước nếu chưa có) – hỏi lại trước khi làm');
  BtnStop := MkBtn(Form1, bkLight, _('Dừng'), 'square', @StopClick);
  BtnUndo := MkBtn(Form1, bkLight, _('Hoàn tác…'), 'undo-2', @UndoClick);
  BtnUndo.Hint := _('Hoàn tác một lần chạy (kể cả lần do theo dõi / lịch) theo nhật ký');
  BtnLog := MkBtn(Form1, bkLight, '', 'history', @LogClick);
  BtnLog.Hint := _('Mở thư mục nhật ký sắp xếp');
  BtnExport := MkBtn(Form1, bkLight, '', 'file-down', @ExportClick);
  BtnExport.Hint := _('Xuất kế hoạch / kết quả ra CSV');

  // ---- dòng thông tin ----
  InfoBar := TPanel.Create(Self);
  InfoBar.Parent := Body;
  InfoBar.Align := alTop;
  InfoBar.Top := Form1.Height;
  InfoBar.Height := S(30);
  InfoBar.BevelOuter := bvNone;
  InfoBar.Color := HexToColor('#F8FAFC');
  InfoBar.OnResize := @LayoutInfo;
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := InfoBar;
  LblInfo.ShowAccelChar := False;
  LblInfo.AutoSize := False;
  LblInfo.Layout := tlCenter;
  LblInfo.Font.Color := ClrText;
  ChkHideKeep := MkChk(InfoBar, _('Ẩn mục bỏ qua'));
  ChkHideKeep.Checked := False;
  ChkHideKeep.OnChange := @HideKeepClick;
  Prog := TProgressBar.Create(Self);
  Prog.Parent := InfoBar;
  Prog.Visible := False;
  Prog.Max := 1000;

  Note := TPanel.Create(Self);
  Note.Parent := Body;
  Note.Align := alBottom;
  Note.Height := S(26);
  Note.BevelOuter := bvNone;
  Note.Color := HexToColor('#FFFBEB');
  Note.Font.Color := HexToColor('#92400E');
  Note.Alignment := taLeftJustify;
  Note.Caption := '   ' + _('Công cụ này THAY ĐỔI dữ liệu – luôn Chạy thử trước; có nhật ký và hoàn tác.');

  // ---- kế hoạch ----
  Tree := TLazVirtualStringTree.Create(Self);
  Tree.Parent := Body;
  Tree.Align := alClient;
  Tree.BorderStyle := bsNone;
  Tree.DefaultNodeHeight := S(24);
  Tree.Header.Height := S(28);
  Tree.Header.Options := [hoVisible, hoColumnResize, hoDblClickResize, hoShowHint];
  Tree.Header.Font.Name := UIFontHead;
  Tree.Header.Font.Style := [fsBold];
  Tree.Header.ParentFont := False;
  Tree.Font.Name := UIFontBody;
  Tree.Font.Size := FS(9);
  Tree.TreeOptions.PaintOptions := [toThemeAware, toUseBlendedImages, toHotTrack, toUseExplorerTheme, toHideFocusRect];
  Tree.TreeOptions.SelectionOptions := [toFullRowSelect, toRightClickSelect, toMultiSelect];
  Tree.TreeOptions.MiscOptions := [toFullRepaintOnResize, toWheelPanning];
  AddCol(_('Quy tắc'), S(150), False);
  AddCol(_('Thao tác'), S(150), False);
  AddCol(_('File'), S(260), False);
  AddCol(_('Đến'), S(300), False);
  AddCol(_('Dung lượng'), S(90), True);
  AddCol(_('Ngày sửa'), S(125), False);
  AddCol(_('Kết quả'), S(220), False);
  Tree.OnGetText := @TreeGetText;
  Tree.OnPaintText := @TreePaintText;
  Tree.OnDblClick := @TreeDblClick;
  PopTree := TPopupMenu.Create(Self);
  PopTree.Images := MakeImageList(Self, S(16));
  NewMi(_('Mở vị trí file'), 'folder-open', @MiRevealSrc);
  NewMi(_('Mở vị trí đích'), 'folder-open', @MiRevealDst);
  NewMi(_('Sao chép đường dẫn'), 'copy', @MiCopyPath);
  Tree.PopupMenu := PopTree;
end;

procedure TOrgPanel.LayoutSide(Sender: TObject);
var
  w, y, i: Integer;
begin
  w := Side.ClientWidth - S(16);
  for i := 0 to Side.ControlCount - 1 do
    if (Side.Controls[i] is TLabel) and (Side.Controls[i].Tag = 1) then
      Side.Controls[i].SetBounds(S(8), S(10), w, S(20));
  y := S(34);
  LbSets.SetBounds(S(8), y, w, Max(S(60), Side.ClientHeight - y - S(80)));
  y := Side.ClientHeight - S(72);
  BtnNew.SetBounds(S(8), y, w - S(36), S(28));
  BtnDel.SetBounds(S(8) + w - S(30), y, S(30), S(28));
  BtnSched.SetBounds(S(8), y + S(34), w, S(28));
end;

procedure TOrgPanel.LayoutForm(Sender: TObject);
var
  lw, x, y, w, h, gap, i, cw, bw, rh: Integer;
begin
  if not Form1.HandleAllocated then
    Exit;
  h := S(28);
  gap := S(8);
  lw := Max(TextW(LblName.Caption, True), TextW(LblFolders.Caption, True)) + S(8);
  w := Form1.ClientWidth - S(20);
  x := S(10);
  // 1: tên | trùng tên
  y := S(8);
  cw := 0;
  for i := 0 to CbConflict.Items.Count - 1 do
    cw := Max(cw, TextW(CbConflict.Items[i]));
  cw := cw + S(40);
  LblName.SetBounds(x, y + S(5), lw, S(20));
  bw := TextW(LblConflict.Caption, True) + S(8);
  EdName.SetBounds(x + lw, y, Max(S(120), w - lw - bw - cw - S(16)), h);
  LblConflict.SetBounds(EdName.Left + EdName.Width + S(16), y + S(5), bw, S(20));
  CbConflict.SetBounds(LblConflict.Left + bw, y, cw, h);
  // 2: thư mục
  y := y + h + gap;
  LblFolders.SetBounds(x, y + S(5), lw, S(20));
  EdFolders.SetBounds(x + lw, y, w - lw - S(36), h);
  BtnFolder.SetBounds(EdFolders.Left + EdFolders.Width + S(6), y, S(30), h);
  // 3: tuỳ chọn
  y := y + h + gap;
  ChkRecurse.SetBounds(x + lw, y + S(3), TextW(ChkRecurse.Caption) + S(28), S(22));
  ChkEmpty.SetBounds(ChkRecurse.Left + ChkRecurse.Width + S(14), y + S(3), TextW(ChkEmpty.Caption) + S(28), S(22));
  // 4: quy tắc
  y := y + S(30);
  LblRules.SetBounds(x, y + S(4), w, S(20));
  y := y + S(26);
  rh := S(112);
  bw := Max(Max(BtnAdd.Width, BtnEdit.Width), BtnPreset.Width);
  LbRules.SetBounds(x, y, w - bw - S(8), rh);
  BtnAdd.SetBounds(x + w - bw, y, bw, S(26));
  BtnEdit.SetBounds(x + w - bw, y + S(30), bw, S(26));
  BtnPreset.SetBounds(x + w - bw, y + S(60), bw, S(26));
  i := (bw - S(8)) div 3;
  BtnUp.SetBounds(x + w - bw, y + S(92), i, S(26));
  BtnDown.SetBounds(BtnUp.Left + i + S(4), y + S(92), i, S(26));
  BtnRDel.SetBounds(BtnDown.Left + i + S(4), y + S(92), i, S(26));
  // 5: theo dõi thư mục · trạng thái · khởi động cùng Windows
  y := y + rh + S(10);
  BtnWatch.SetBounds(x, y, BtnWatch.Width, h);
  cw := 0;
  if ChkAutoStart.Visible then
  begin
    cw := TextW(ChkAutoStart.Caption) + S(28);
    ChkAutoStart.SetBounds(w + S(10) - cw, y + S(3), cw, S(22));
  end;
  LblWatch.SetBounds(BtnWatch.Left + BtnWatch.Width + S(12), y + S(5),
    Max(S(50), w - BtnWatch.Width - cw - S(30)), S(20));
  // 6: nút
  y := y + h + gap;
  x := w + S(10);
  for i := 0 to 6 do
    case i of
      0: with BtnExport do begin x := x - S(30); SetBounds(x, y, S(30), h); end;
      1: with BtnLog do begin x := x - S(36); SetBounds(x, y, S(30), h); end;
      2: with BtnUndo do begin x := x - Width - S(8); SetBounds(x, y, Width, h); end;
      3: with BtnStop do begin x := x - Width - S(8); SetBounds(x, y, Width, h); end;
      4: with BtnRun do begin x := x - Width - S(8); SetBounds(x, y, Width, h); end;
      5: with BtnPlan do begin x := x - Width - S(8); SetBounds(x, y, Width, h); end;
      6: with BtnSave do begin x := x - Width - S(8); SetBounds(x, y, Width, h); end;
    end;
  Form1.Height := y + h + S(10);

end;

procedure TOrgPanel.LayoutInfo(Sender: TObject);
var
  pw, cw: Integer;
begin
  pw := IfThen(Prog.Visible, S(220), 0);
  cw := TextW(ChkHideKeep.Caption) + S(28);
  ChkHideKeep.SetBounds(InfoBar.ClientWidth - S(10) - cw, S(4), cw, S(22));
  LblInfo.SetBounds(S(10), 0, Max(S(50), InfoBar.ClientWidth - S(30) - pw - cw - S(8)), InfoBar.ClientHeight);
  if Prog.Visible then
    Prog.SetBounds(ChkHideKeep.Left - S(10) - pw, (InfoBar.ClientHeight - S(14)) div 2, pw, S(14));
end;

function TOrgPanel.ReadSet: TOrgSet;
begin
  Result := DefaultOrgSet;
  Result.Name := Trim(EdName.Text);
  Result.Folders := SplitFolders(EdFolders.Text);
  Result.Recurse := ChkRecurse.Checked;
  Result.RemoveEmpty := ChkEmpty.Checked;
  Result.Conflict := TOrgConflict(EnsureRange(CbConflict.ItemIndex, 0, 2));
  Result.Rules := Copy(FRules);
  Result.Watch := (Result.Name <> '') and (FindWatcher(Result.Name) <> nil);
end;

procedure TOrgPanel.ShowSet(const S: TOrgSet);
begin
  FLoading := True;
  try
    EdName.Text := S.Name;
    EdFolders.Text := string.Join(' | ', S.Folders);
    ChkRecurse.Checked := S.Recurse;
    ChkEmpty.Checked := S.RemoveEmpty;
    CbConflict.ItemIndex := Ord(S.Conflict);
    FRules := Copy(S.Rules);
    RefreshRules;
  finally
    FLoading := False;
  end;
  UpdateWatchUI;
end;

function TOrgPanel.SetSig(const S: TOrgSet): string;
var
  i, k: Integer;
begin
  Result := string.Join('|', S.Folders) + #1 + BoolToStr(S.Recurse, True) + IntToStr(Ord(S.Conflict));
  for i := 0 to High(S.Rules) do
    with S.Rules[i] do
    begin
      Result := Result + #2 + BoolToStr(Enabled, True) + BoolToStr(MatchAll, True) + IntToStr(Ord(Action)) + Target;
      for k := 0 to High(Conds) do
        Result := Result + #3 + IntToStr(Ord(Conds[k].Field)) + IntToStr(Ord(Conds[k].Op)) + Conds[k].Value;
    end;
end;

procedure TOrgPanel.RefreshSets;
var
  keep, nm: string;
  i: Integer;
  names: TStringList;
begin
  keep := '';
  if LbSets.ItemIndex >= 0 then
    keep := TrimLeft(StringReplace(LbSets.Items[LbSets.ItemIndex], '● ', '', []));
  names := TStringList.Create;
  try
    ListOrgSets(names);
    LbSets.Items.BeginUpdate;
    try
      LbSets.Items.Clear;
      for i := 0 to names.Count - 1 do
      begin
        nm := names[i];
        if FindWatcher(nm) <> nil then
          LbSets.Items.AddObject('● ' + nm, TObject(PtrInt(i)))
        else
          LbSets.Items.AddObject(nm, TObject(PtrInt(i)));
        if nm = keep then
          LbSets.ItemIndex := LbSets.Items.Count - 1;
      end;
    finally
      LbSets.Items.EndUpdate;
    end;
  finally
    names.Free;
  end;
end;

function SetNameAt(L: TListBox; I: Integer): string;
begin
  Result := L.Items[I];
  if AnsiStartsStr('● ', Result) then
    Delete(Result, 1, Length('● '));
end;

procedure TOrgPanel.RefreshRules;
var
  i, keep: Integer;
begin
  keep := LbRules.ItemIndex;
  LbRules.Items.BeginUpdate;
  try
    LbRules.Items.Clear;
    for i := 0 to High(FRules) do
    begin
      LbRules.Items.Add(IntToStr(i + 1) + '. ' + IfThen(FRules[i].Name <> '', FRules[i].Name + ' – ', '') +
        OrgRuleText(FRules[i]));
      LbRules.Checked[i] := FRules[i].Enabled;
    end;
  finally
    LbRules.Items.EndUpdate;
  end;
  if (keep >= 0) and (keep < LbRules.Items.Count) then
    LbRules.ItemIndex := keep;
end;

procedure TOrgPanel.SetClick(Sender: TObject);
var
  s: TOrgSet;
begin
  if (LbSets.ItemIndex < 0) or Busy then
    Exit;
  if LoadOrgSet(SetNameAt(LbSets, LbSets.ItemIndex), s) then
  begin
    ShowSet(s);
    FreeAndNil(FPlan);
    FillRows;
    UpdateInfo;
  end;
  UpdateButtons;
end;

procedure TOrgPanel.NewClick(Sender: TObject);
begin
  LbSets.ItemIndex := -1;
  ShowSet(DefaultOrgSet);
  FreeAndNil(FPlan);
  FillRows;
  UpdateInfo;
  UpdateButtons;
end;

procedure TOrgPanel.DelClick(Sender: TObject);
var
  nm, e: string;
begin
  if LbSets.ItemIndex < 0 then
    Exit;
  nm := SetNameAt(LbSets, LbSets.ItemIndex);
  if MessageDlg(_('Xoá bộ quy tắc'), Format(_('Xoá bộ quy tắc "%s"? (Không đụng tới file; theo dõi và lịch chạy cũng bị gỡ.)'),
    [nm]), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  StopWatch(nm, False);
  if TaskScheduled(OrgSetTaskName(nm)) then
    ScheduleTask(OrgSetTaskName(nm), '', 0, 0, '', e);
  DeleteOrgSet(nm);
  RefreshSets;
  NewClick(nil);
end;

procedure TOrgPanel.SaveClick(Sender: TObject);
var
  s: TOrgSet;
  nm: string;
  watching: Boolean;
begin
  s := ReadSet;
  if s.Name = '' then
  begin
    nm := '';
    if not InputQuery(_('Lưu bộ quy tắc'), _('Tên bộ quy tắc:'), nm) or (Trim(nm) = '') then
      Exit;
    s.Name := Trim(nm);
    EdName.Text := s.Name;
  end;
  watching := FindWatcher(s.Name) <> nil;
  s.Watch := watching;
  SaveOrgSet(s);
  // đang theo dõi → chạy lại theo cấu hình mới
  if watching then
  begin
    StopWatch(s.Name, False);
    StartWatch(s.Name);
  end;
  RefreshSets;
  LbSets.ItemIndex := -1;
  for nm in LbSets.Items do
    if SetNameAt(LbSets, LbSets.Items.IndexOf(nm)) = s.Name then
      LbSets.ItemIndex := LbSets.Items.IndexOf(nm);
  UpdateButtons;
end;

procedure TOrgPanel.SchedClick(Sender: TObject);
var
  f: TForm;
  rg: TRadioGroup;
  cbDay, cbHours: TComboBox;
  edT: TEdit;
  lb, lbCmd: TLabel;
  bOk, bCancel: TButton;
  nm, err: string;
  sched: Boolean;
  i: Integer;
begin
  if LbSets.ItemIndex < 0 then
  begin
    MessageDlg(_('Lịch chạy'), _('Lưu bộ quy tắc rồi chọn nó trong danh sách để đặt lịch.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if not ProAllowed(pfOrgSchedule) then
  begin
    ProLockedDlg(pfOrgSchedule);
    Exit;
  end;
  nm := SetNameAt(LbSets, LbSets.ItemIndex);
  // lịch dùng chung: Cài đặt › Lịch & tác vụ; lưu xong gỡ tác vụ kiểu cũ (nếu có)
  if Assigned(JobScheduleHook) then
  begin
    if JobScheduleHook(jkOrganize, nm) and TaskScheduled(OrgSetTaskName(nm)) then
      ScheduleTask(OrgSetTaskName(nm), '', 0, 0, '', err);
    Exit;
  end;
  sched := TaskScheduled(OrgSetTaskName(nm));
  f := TForm.CreateNew(nil);
  try
    f.Caption := _('Lịch chạy – ') + nm;
    f.Position := poOwnerFormCenter;
    f.BorderStyle := bsDialog;
    f.ClientWidth := S(480);
    f.ClientHeight := S(270);
    f.Font.Name := UIFontBody;
    rg := TRadioGroup.Create(f);
    rg.Parent := f;
    rg.SetBounds(S(12), S(10), S(200), S(120));
    rg.Caption := _('Chạy');
    rg.Items.Add(_('Không theo lịch'));
    rg.Items.Add(_('Hằng ngày'));
    rg.Items.Add(_('Hằng tuần'));
    rg.Items.Add(_('Mỗi vài giờ'));
    rg.ItemIndex := 1;
    lb := TLabel.Create(f);
    lb.Parent := f;
    lb.SetBounds(S(228), S(22), S(100), S(20));
    lb.Caption := _('Lúc (HH:MM)');
    edT := TEdit.Create(f);
    edT.Parent := f;
    edT.SetBounds(S(340), S(18), S(120), S(26));
    edT.Text := '12:00';
    lb := TLabel.Create(f);
    lb.Parent := f;
    lb.SetBounds(S(228), S(58), S(100), S(20));
    lb.Caption := _('Thứ');
    cbDay := TComboBox.Create(f);
    cbDay.Parent := f;
    cbDay.Style := csDropDownList;
    cbDay.SetBounds(S(340), S(54), S(120), S(26));
    for i := 2 to 7 do
      cbDay.Items.Add(_('Thứ ') + IntToStr(i));
    cbDay.Items.Add(_('Chủ nhật'));
    cbDay.ItemIndex := 4;
    lb := TLabel.Create(f);
    lb.Parent := f;
    lb.SetBounds(S(228), S(94), S(110), S(20));
    lb.Caption := _('Cách (giờ)');
    cbHours := TComboBox.Create(f);
    cbHours.Parent := f;
    cbHours.Style := csDropDownList;
    cbHours.SetBounds(S(340), S(90), S(120), S(26));
    cbHours.Items.CommaText := '1,2,3,4,6,8,12';
    cbHours.ItemIndex := 0;
    lbCmd := TLabel.Create(f);
    lbCmd.Parent := f;
    lbCmd.WordWrap := True;
    lbCmd.AutoSize := False;
    lbCmd.SetBounds(S(12), S(140), S(456), S(80));
    lbCmd.Caption := IfThen(sched, _('Đang có lịch trong Task Scheduler.') + ' ', '') +
      _('Lệnh chạy (tài khoản hiện tại, quyền cao nhất):') + LineEnding + OrgSetCommand(nm) + LineEnding +
      _('Lịch chạy dùng bộ quy tắc đã lưu; mỗi lần chạy có nhật ký riêng, hoàn tác được.');
    bOk := TButton.Create(f);
    bOk.Parent := f;
    bOk.Caption := 'OK';
    bOk.ModalResult := mrOk;
    bOk.Default := True;
    bOk.SetBounds(S(290), S(230), S(84), S(30));
    bCancel := TButton.Create(f);
    bCancel.Parent := f;
    bCancel.Caption := _('Huỷ');
    bCancel.ModalResult := mrCancel;
    bCancel.Cancel := True;
    bCancel.SetBounds(S(384), S(230), S(84), S(30));
    if f.ShowModal <> mrOk then
      Exit;
    if rg.ItemIndex = 3 then
      i := StrToIntDef(cbHours.Text, 1)
    else
      i := cbDay.ItemIndex + 1;
    if ScheduleTask(OrgSetTaskName(nm), OrgSetCommand(nm), rg.ItemIndex, i, Trim(edT.Text), err) then
      MessageDlg(_('Lịch chạy'), IfThen(rg.ItemIndex = 0, _('Đã gỡ lịch chạy.'), _('Đã đặt lịch trong Task Scheduler: ') +
        OrgSetTaskName(nm)), mtInformation, [mbOK], 0)
    else if err <> '' then
      MessageDlg(_('Lịch chạy'), err, mtWarning, [mbOK], 0);
  finally
    f.Free;
  end;
end;

procedure TOrgPanel.FolderClick(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    d.Title := _('Thêm thư mục cần sắp xếp');
    if d.Execute then
    begin
      if Trim(EdFolders.Text) = '' then
        EdFolders.Text := d.FileName
      else
        EdFolders.Text := Trim(EdFolders.Text) + ' | ' + d.FileName;
    end;
  finally
    d.Free;
  end;
end;

function FirstFolder(E: TEdit): string;
var
  f: TStringArray;
begin
  f := SplitFolders(E.Text);
  if Length(f) > 0 then
    Result := f[0]
  else
    Result := '';
end;

procedure TOrgPanel.RuleAddClick(Sender: TObject);
var
  r: TOrgRule;
begin
  r := NewOrgRule;
  if not EditRule(Self, r, FirstFolder(EdFolders)) then
    Exit;
  SetLength(FRules, Length(FRules) + 1);
  FRules[High(FRules)] := r;
  RefreshRules;
  LbRules.ItemIndex := High(FRules);
end;

procedure TOrgPanel.RuleEditClick(Sender: TObject);
var
  i: Integer;
  r: TOrgRule;
begin
  i := LbRules.ItemIndex;
  if (i < 0) or (i > High(FRules)) then
    Exit;
  r := FRules[i];
  r.Conds := Copy(FRules[i].Conds);
  if EditRule(Self, r, FirstFolder(EdFolders)) then
  begin
    FRules[i] := r;
    RefreshRules;
  end;
end;

procedure TOrgPanel.RuleDelClick(Sender: TObject);
var
  i, k: Integer;
begin
  i := LbRules.ItemIndex;
  if (i < 0) or (i > High(FRules)) then
    Exit;
  for k := i to High(FRules) - 1 do
    FRules[k] := FRules[k + 1];
  SetLength(FRules, Length(FRules) - 1);
  RefreshRules;
  LbRules.ItemIndex := Min(i, High(FRules));
end;

procedure TOrgPanel.RuleUpClick(Sender: TObject);
var
  i: Integer;
  t: TOrgRule;
begin
  i := LbRules.ItemIndex;
  if (i < 1) or (i > High(FRules)) then
    Exit;
  t := FRules[i - 1];
  FRules[i - 1] := FRules[i];
  FRules[i] := t;
  RefreshRules;
  LbRules.ItemIndex := i - 1;
end;

procedure TOrgPanel.RuleDownClick(Sender: TObject);
var
  i: Integer;
  t: TOrgRule;
begin
  i := LbRules.ItemIndex;
  if (i < 0) or (i >= High(FRules)) then
    Exit;
  t := FRules[i + 1];
  FRules[i + 1] := FRules[i];
  FRules[i] := t;
  RefreshRules;
  LbRules.ItemIndex := i + 1;
end;

procedure TOrgPanel.RuleCheck(Sender: TObject; Index: Integer);
begin
  if (Index >= 0) and (Index <= High(FRules)) then
    FRules[Index].Enabled := LbRules.Checked[Index];
end;

procedure TOrgPanel.PresetClick(Sender: TObject);
var
  p: TPoint;
begin
  p := BtnPreset.ClientToScreen(Point(0, BtnPreset.Height));
  PopPreset.PopUp(p.X, p.Y);
end;

procedure TOrgPanel.PresetItemClick(Sender: TObject);
var
  r: TOrgRules;
  i: Integer;
begin
  r := OrgPresetRules(TMenuItem(Sender).Tag);
  for i := 0 to High(r) do
  begin
    SetLength(FRules, Length(FRules) + 1);
    FRules[High(FRules)] := r[i];
  end;
  if Trim(EdName.Text) = '' then
    EdName.Text := TMenuItem(Sender).Caption;
  RefreshRules;
end;

{ ---------- theo dõi ---------- }

function TOrgPanel.FindWatcher(const AName: string): TOrgWatcher;
var
  i: Integer;
begin
  for i := 0 to FWatchers.Count - 1 do
    if TOrgWatcher(FWatchers[i]).OrgSet.Name = AName then
      Exit(TOrgWatcher(FWatchers[i]));
  Result := nil;
end;

function TOrgPanel.StartWatch(const AName: string): Boolean;
var
  s: TOrgSet;
  w: TOrgWatcher;
begin
  Result := False;
  if (FindWatcher(AName) <> nil) or not LoadOrgSet(AName, s) or (OrgSetProblem(s) <> '') then
    Exit;
  w := TOrgWatcher.Create(s);
  w.SyncEvents := True;
  w.OnBatch := @WatchBatch;
  FWatchers.Add(w);
  w.Start;
  SetOrgWatch(AName, True);
  Result := True;
  DoWatchChange;
end;

procedure TOrgPanel.StopWatch(const AName: string; Persist: Boolean);
var
  w: TOrgWatcher;
begin
  w := FindWatcher(AName);
  if w = nil then
    Exit;
  FWatchers.Remove(w);
  w.Terminate;
  w.WaitFor;
  w.Free;
  if not Persist then
    SetOrgWatch(AName, False);
  DoWatchChange;
end;

procedure TOrgPanel.StopAllWatchers(Persist: Boolean);
begin
  while FWatchers.Count > 0 do
    StopWatch(TOrgWatcher(FWatchers[0]).OrgSet.Name, Persist);
end;

function TOrgPanel.WatchCount: Integer;
begin
  Result := FWatchers.Count;
end;

function TOrgPanel.WatchSummary: string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to FWatchers.Count - 1 do
    Result := Result + IfThen(Result <> '', ', ', '') + TOrgWatcher(FWatchers[i]).OrgSet.Name;
end;

procedure TOrgPanel.StartSavedWatchers;
var
  names: TStringList;
  i: Integer;
  s: TOrgSet;
begin
  if not ProAllowed(pfOrgWatch) then
    Exit;
  names := TStringList.Create;
  try
    ListOrgSets(names);
    for i := 0 to names.Count - 1 do
      if LoadOrgSet(names[i], s) and s.Watch then
        StartWatch(names[i]);
  finally
    names.Free;
  end;
  RefreshSets;
  UpdateWatchUI;
end;

procedure TOrgPanel.DoWatchChange;
begin
  if Assigned(OnWatchChange) then
    OnWatchChange(Self);
end;

procedure TOrgPanel.WatchBatch(const ASetName: string; const Stats: TOrgRunStats; NActions: Integer);
begin
  FLastLog := Stats.LogFile;
  UpdateWatchUI;
  if Assigned(OnWatchBatch) then
    OnWatchBatch(ASetName, Stats, NActions);
end;

procedure TOrgPanel.UpdateWatchUI;
var
  w: TOrgWatcher;
  nm: string;
begin
  if (BtnWatch = nil) or (LblWatch = nil) then
    Exit;
  nm := Trim(EdName.Text);
  w := nil;
  if nm <> '' then
    w := FindWatcher(nm);
  if w <> nil then
  begin
    BtnWatch.Kind := bkOk;
    BtnWatch.Icon := 'check';
    BtnWatch.Caption := _('Đang theo dõi');
    LblWatch.Caption := _('Tự sắp xếp khi có file mới') + IfThen(w.LastRun > 0, ' · ' + Format(_('lần cuối %s: %d file'),
      [FormatDateTime('hh:nn', w.LastRun), w.TotalDone]), '') +
      IfThen(w.TotalFailed > 0, ' · ' + Format(_('%d lỗi'), [w.TotalFailed]), '');
  end
  else
  begin
    BtnWatch.Kind := bkLight;
    BtnWatch.Icon := 'eye';
    BtnWatch.Caption := _('Theo dõi thư mục') + ProSuffix;
    if WatchCount > 0 then
      LblWatch.Caption := _('Đang theo dõi: ') + WatchSummary
    else
      LblWatch.Caption := '';
  end;
  BtnWatch.FitWidth;
  LayoutForm(nil);
end;

procedure TOrgPanel.WatchClick(Sender: TObject);
var
  s: TOrgSet;
  e: string;
begin
  s := ReadSet;
  if (s.Name <> '') and (FindWatcher(s.Name) <> nil) then
  begin
    StopWatch(s.Name, False);
    RefreshSets;
    UpdateWatchUI;
    Exit;
  end;
  if not ProAllowed(pfOrgWatch) then
  begin
    ProLockedDlg(pfOrgWatch);
    Exit;
  end;
  e := OrgSetProblem(s);
  if e <> '' then
  begin
    MessageDlg(_('Theo dõi thư mục'), e, mtWarning, [mbOK], 0);
    Exit;
  end;
  if MessageDlg(_('Theo dõi thư mục'), Format(_('Theo dõi %s:'), [string.Join(', ', s.Folders)]) + LineEnding + LineEnding +
    _('Mỗi khi có file mới hoặc file bị sửa (sau khi đã ghi xong), tFolderAudit TỰ ĐỘNG áp dụng bộ quy tắc – không hỏi lại. ') +
    _('Mọi thao tác vẫn ghi nhật ký và hoàn tác được.') + LineEnding + LineEnding +
    _('Nên bấm Chạy thử để xem kế hoạch trước. Bộ quy tắc sẽ được lưu. Bật theo dõi?'), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  if s.Name = '' then
  begin
    SaveClick(nil);
    s := ReadSet;
    if s.Name = '' then
      Exit;
  end;
  s.Watch := True;
  SaveOrgSet(s);
  StartWatch(s.Name);
  RefreshSets;
  UpdateWatchUI;
end;

procedure TOrgPanel.AutoStartClick(Sender: TObject);
begin
  if FLoading then
    Exit;
  SetOrgAutoStart(ChkAutoStart.Checked);
end;

{ ---------- chạy thử / chạy ---------- }

procedure TOrgPanel.StartThread(ARun: Boolean);
begin
  FreeAndNil(FOld);
  FThread := TOrgThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.RunMode := ARun;
  if ARun then
    FThread.Plan := FPlan
  else
    FThread.OSet := ReadSet;
  FThread.OnTerminate := @ThreadDone;
  Prog.Position := 0;
  Prog.Visible := True;
  LayoutInfo(nil);
  Timer.Enabled := True;
  FThread.Start;
  UpdateButtons;
  TimerTick(nil);
end;

procedure TOrgPanel.PlanClick(Sender: TObject);
var
  s: TOrgSet;
  e: string;
begin
  if Busy then
    Exit;
  s := ReadSet;
  e := OrgSetProblem(s);
  if e <> '' then
  begin
    MessageDlg(_('Sắp xếp theo quy tắc'), e, mtWarning, [mbOK], 0);
    FPendingRun := False;
    Exit;
  end;
  FreeAndNil(FPlan);
  FillRows;
  FPlanSig := SetSig(s);
  StartThread(False);
end;

function TOrgPanel.ConfirmRun: Boolean;
var
  i, nMove, nCopy, nDel: Integer;
  s: string;
begin
  if (FPlan = nil) or (FPlan.NAction = 0) then
  begin
    MessageDlg(_('Sắp xếp theo quy tắc'), _('Không có file nào cần sắp xếp.'), mtInformation, [mbOK], 0);
    Exit(False);
  end;
  nMove := 0;
  nCopy := 0;
  nDel := 0;
  for i := 0 to FPlan.Count - 1 do
    if FPlan.Items[i].Kind <> okConflict then
      case FPlan.Items[i].Action of
        oaMove, oaRename: Inc(nMove);
        oaCopy: Inc(nCopy);
        oaQuarantine, oaRecycle: Inc(nDel);
      end;
  s := Format(_('Sắp xếp %s file (%s):'), [FmtInt(FPlan.NAction), FmtSize(FPlan.Bytes)]);
  if nMove > 0 then
    s := s + LineEnding + '• ' + Format(_('%s file dời chỗ / đổi tên'), [FmtInt(nMove)]);
  if nCopy > 0 then
    s := s + LineEnding + '• ' + Format(_('%s file chép'), [FmtInt(nCopy)]);
  if nDel > 0 then
    s := s + LineEnding + '• ' + Format(_('%s file dời vào cách ly / Thùng rác'), [FmtInt(nDel)]);
  s := s + LineEnding + LineEnding + _('Mọi thao tác được ghi nhật ký; Hoàn tác trả lại được (trừ file đã vào Thùng rác). Tiếp tục?');
  Result := MessageDlg(_('Xác nhận'), s, mtWarning, [mbYes, mbNo], 0) = mrYes;
end;

procedure TOrgPanel.RunClick(Sender: TObject);
begin
  if Busy then
    Exit;
  if (FPlan = nil) or (SetSig(ReadSet) <> FPlanSig) then
  begin
    FPendingRun := True;
    PlanClick(nil);
    Exit;
  end;
  if not ConfirmRun then
    Exit;
  StartThread(True);
end;

procedure TOrgPanel.StopClick(Sender: TObject);
begin
  if FThread <> nil then
    FThread.Cancel := True;
end;

procedure TOrgPanel.TimerTick(Sender: TObject);
var
  t: TOrgThread;
begin
  t := FThread;
  if t = nil then
    Exit;
  if not t.RunMode then
  begin
    LblInfo.Caption := Format(_('Chạy thử – đang xét: %s file…'), [FmtInt(t.PDone)]);
    Prog.Style := pbstMarquee;
  end
  else
  begin
    LblInfo.Caption := Format(_('Đang sắp xếp: %s / %s'), [FmtInt(t.PDone), FmtInt(t.PTotal)]);
    Prog.Style := pbstNormal;
    if t.PTotal > 0 then
      Prog.Position := Round(Min(1.0, t.PDone / t.PTotal) * 1000);
    Tree.Invalidate;
  end;
end;

procedure TOrgPanel.ThreadDone(Sender: TObject);
var
  t: TOrgThread;
begin
  t := FThread;
  FThread := nil;
  Timer.Enabled := False;
  Prog.Visible := False;
  LayoutInfo(nil);
  if t = nil then
    Exit;
  FOld := t;
  if t.Err <> '' then
  begin
    MessageDlg(_('Sắp xếp theo quy tắc'), _('Lỗi: ') + t.Err, mtError, [mbOK], 0);
    FPendingRun := False;
  end;
  if not t.RunMode then
  begin
    FPlan := t.Plan;
    t.Plan := nil;
    FillRows;
    UpdateInfo;
    UpdateButtons;
    if t.Cancel then
    begin
      FPendingRun := False;
      FreeAndNil(FPlan);
      FillRows;
      LblInfo.Caption := _('Đã dừng chạy thử.');
    end
    else if FPendingRun then
      // hỏi & chạy thật sau khi OnTerminate xong – StartThread giải phóng FOld (chính luồng đang gọi OnTerminate)
      // ngay trong OnTerminate thì WaitFor chờ chính nó mãi
      Application.QueueAsyncCall(@PendingRunAsync, 0);
    Exit;
  end;
  t.Plan := nil;
  FLastLog := t.Stats.LogFile;
  FPlanSig := '';
  FillRows;
  UpdateButtons;
  LblInfo.Caption := IfThen(t.Stats.Cancelled, _('Đã dừng: '), _('Xong: ')) +
    Format(_('%d file · %d lỗi · %d bỏ qua · %s'), [t.Stats.Done, t.Stats.Failed, t.Stats.Skipped, FmtDuration(t.Stats.ElapsedMs)]);
  if (t.Stats.Failed > 0) and not t.Stats.Cancelled then
    MessageDlg(_('Sắp xếp theo quy tắc'), Format(_('%d mục lỗi – xem cột Kết quả và nhật ký:'), [t.Stats.Failed]) +
      LineEnding + FLastLog, mtWarning, [mbOK], 0);
end;

procedure TOrgPanel.FillRows;
var
  i, n: Integer;
begin
  Tree.Clear;
  if FPlan = nil then
  begin
    FRows := nil;
    Exit;
  end;
  SetLength(FRows, FPlan.Count);
  n := 0;
  for i := 0 to FPlan.Count - 1 do
    if not ChkHideKeep.Checked or (FPlan.Items[i].Kind <> okConflict) or (FPlan.Items[i].State = osFailed) then
    begin
      FRows[n] := i;
      Inc(n);
    end;
  SetLength(FRows, n);
  Tree.RootNodeCount := n;
end;

procedure TOrgPanel.HideKeepClick(Sender: TObject);
begin
  FillRows;
end;

procedure TOrgPanel.UpdateInfo;
begin
  if Busy then
    Exit;
  if FPlan = nil then
  begin
    LblInfo.Caption := _('Chọn thư mục, thêm quy tắc (hoặc Mẫu…) rồi bấm Chạy thử để xem kế hoạch – chưa có gì thay đổi.');
    Exit;
  end;
  LblInfo.Caption := Format(_('Kế hoạch: đã xét %s file · %s file sẽ sắp xếp (%s) · %s giữ nguyên · %s trùng tên bỏ qua · %s không khớp quy tắc nào'),
    [FmtInt(FPlan.NFiles), FmtInt(FPlan.NAction), FmtSize(FPlan.Bytes), FmtInt(FPlan.NKeep), FmtInt(FPlan.NConflict),
    FmtInt(FPlan.NNoRule)]);
  if FPlan.Errors.Count > 0 then
    LblInfo.Caption := LblInfo.Caption + ' · ' + FPlan.Errors[0];
end;

procedure TOrgPanel.UpdateButtons;
var
  b: Boolean;
begin
  b := Busy;
  BtnPlan.Enabled := not b;
  BtnRun.Enabled := not b;
  BtnStop.Enabled := b;
  BtnSave.Enabled := not b;
  BtnNew.Enabled := not b;
  BtnDel.Enabled := not b and (LbSets.ItemIndex >= 0);
  BtnSched.Enabled := not b and (LbSets.ItemIndex >= 0);
  BtnUndo.Enabled := not b;
  BtnExport.Enabled := not b and (FPlan <> nil);
end;

function TOrgPanel.Busy: Boolean;
begin
  Result := FThread <> nil;
end;

procedure TOrgPanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    FThread.Cancel := True;
    FThread.WaitFor;
    FThread.OnTerminate := nil;
    if not FThread.RunMode then
      FThread.Plan.Free;
    FreeAndNil(FThread);
    Timer.Enabled := False;
  end;
end;

procedure TOrgPanel.Activated;
begin
  LayoutForm(nil);
  LayoutSide(nil);
  LayoutInfo(nil);
  UpdateWatchUI;
end;

procedure TOrgPanel.DemoPlan(const Folder: string; Preset: Integer);
var
  s: TOrgSet;
begin
  s := DefaultOrgSet;
  s.Folders := [Folder];
  s.Rules := OrgPresetRules(EnsureRange(Preset, 0, OrgPresetCount - 1));
  ShowSet(s);
  EdName.Text := OrgPresetName(EnsureRange(Preset, 0, OrgPresetCount - 1));
  PlanClick(nil);
  if GetEnvironmentVariable('TFA_ORG_EDIT') <> '' then
  begin
    LbRules.ItemIndex := StrToIntDef(GetEnvironmentVariable('TFA_ORG_EDIT'), 0);
    RuleEditClick(nil);
  end;
end;

procedure TOrgPanel.UndoClick(Sender: TObject);
const
  DlgKind: array[Boolean] of TMsgDlgType = (mtInformation, mtWarning);
var
  d: TOpenDialog;
  errs: TStringList;
  n: Integer;
  fn: string;
begin
  d := TOpenDialog.Create(Self);
  errs := TStringList.Create;
  try
    d.Title := _('Chọn nhật ký lần chạy cần hoàn tác');
    d.Filter := _('Nhật ký sắp xếp') + ' (*.csv)|*.csv';
    d.InitialDir := OrgLogDir;
    if FLastLog <> '' then
      d.FileName := FLastLog;
    if not d.Execute then
      Exit;
    fn := d.FileName;
    if MessageDlg(_('Hoàn tác'), _('Hoàn tác lần chạy theo nhật ký:') + LineEnding + fn + LineEnding + LineEnding +
      _('Dời file về chỗ cũ, gỡ bản đã chép (nếu chưa bị sửa), trả file từ thư mục cách ly, tạo lại thư mục đã xoá. Tiếp tục?'),
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;
    Screen.Cursor := crHourGlass;
    try
      UndoCopyRun(fn, errs, n);
    finally
      Screen.Cursor := crDefault;
    end;
    MessageDlg(_('Hoàn tác'), Format(_('Đã hoàn tác %d mục.'), [n]) +
      IfThen(errs.Count > 0, LineEnding + LineEnding + Format(_('%d mục không hoàn tác được:'), [errs.Count]) + LineEnding +
      Copy(errs.Text, 1, 1500), ''), DlgKind[errs.Count > 0], [mbOK], 0);
    FreeAndNil(FPlan);
    FillRows;
    UpdateInfo;
  finally
    errs.Free;
    d.Free;
  end;
end;

procedure TOrgPanel.LogClick(Sender: TObject);
begin
  ForceDirectories(OrgLogDir);
  ShellOpen(OrgLogDir);
end;

procedure TOrgPanel.ExportClick(Sender: TObject);
var
  d: TSaveDialog;
begin
  if FPlan = nil then
    Exit;
  d := TSaveDialog.Create(Self);
  try
    d.Title := _('Xuất kế hoạch (CSV)');
    d.Filter := 'CSV (*.csv)|*.csv';
    d.DefaultExt := 'csv';
    d.FileName := 'ke-hoach-sap-xep_' + FormatDateTime('yyyy-mm-dd', Now) + '.csv';
    d.Options := d.Options + [ofOverwritePrompt];
    if d.Execute then
    begin
      WriteOrgPlanCsv(FPlan, d.FileName);
      RevealInExplorer(d.FileName);
    end;
  finally
    d.Free;
  end;
end;

{ ---------- danh sách kế hoạch ---------- }

function TOrgPanel.ItemOf(Node: PVirtualNode): Integer;
begin
  Result := -1;
  if (Node = nil) or (FPlan = nil) or (Integer(Node^.Index) >= Length(FRows)) then
    Exit;
  Result := FRows[Node^.Index];
  if Result >= FPlan.Count then
    Result := -1;
end;

function RelTo(const Path, Root: string): string;
begin
  if (Root <> '') and AnsiStartsText(IncludeTrailingPathDelimiter(Root), Path) then
    Result := Copy(Path, Length(IncludeTrailingPathDelimiter(Root)) + 1, MaxInt)
  else
    Result := Path;
end;

procedure TOrgPanel.TreeGetText(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  TextType: TVSTTextType; var CellText: String);
var
  i: Integer;
  rn: string;
begin
  CellText := '';
  i := ItemOf(Node);
  if i < 0 then
    Exit;
  with FPlan.Items[i] do
    case Column of
      COL_RULE:
        begin
          rn := '';
          if Rule <= High(FPlan.OSet.Rules) then
            rn := FPlan.OSet.Rules[Rule].Name;
          CellText := IntToStr(Rule + 1) + IfThen(rn <> '', '. ' + rn, '');
        end;
      COL_ACT: CellText := OrgActionName(Action);
      COL_SRC: CellText := RelTo(Src, IfThen(Length(FPlan.OSet.Folders) = 1, Root, ''));
      COL_DST: if Action = oaRecycle then CellText := _('Thùng rác') else CellText := RelTo(Dst, Root);
      COL_SIZE: CellText := FmtSize(Size);
      COL_TIME: CellText := FmtDate(MTime);
      COL_RES:
        case State of
          osDone: CellText := 'OK' + IfThen(Kind in [okRenamed, okReplace], ' · ' + OrgKindName(Kind), '');
          osFailed: CellText := _('Lỗi: ') + Note;
          osSkippedRun: CellText := IfThen(Note <> '', Note, OrgKindName(okConflict));
        else
          CellText := OrgKindName(Kind);
        end;
    end;
end;

procedure TOrgPanel.TreePaintText(Sender: TBaseVirtualTree; const TargetCanvas: TCanvas; Node: PVirtualNode;
  Column: TColumnIndex; TextType: TVSTTextType);
var
  i: Integer;
begin
  i := ItemOf(Node);
  if i < 0 then
    Exit;
  if Column = COL_ACT then
  begin
    TargetCanvas.Font.Color := ActColor(FPlan.Items[i].Action, FPlan.Items[i].Kind);
    TargetCanvas.Font.Style := [fsBold];
  end
  else if Column = COL_RES then
    case FPlan.Items[i].State of
      osDone: TargetCanvas.Font.Color := HexToColor('#15803D');
      osFailed: TargetCanvas.Font.Color := HexToColor('#DC2626');
    else
      if FPlan.Items[i].Kind in [okConflict, okRenamed, okReplace] then
        TargetCanvas.Font.Color := HexToColor('#B45309');
    end;
end;

procedure TOrgPanel.TreeDblClick(Sender: TObject);
var
  i: Integer;
begin
  i := ItemOf(Tree.FocusedNode);
  if i < 0 then
    Exit;
  if FPlan.Items[i].State = osDone then
    MiRevealDst(nil)
  else
    MiRevealSrc(nil);
end;

procedure TOrgPanel.MiRevealSrc(Sender: TObject);
var
  i: Integer;
begin
  i := ItemOf(Tree.FocusedNode);
  if i < 0 then
    Exit;
  if PathExists(FPlan.Items[i].Src) then
    RevealInExplorer(FPlan.Items[i].Src)
  else
    ShellOpen(ExtractFileDir(FPlan.Items[i].Src));
end;

procedure TOrgPanel.MiRevealDst(Sender: TObject);
var
  i: Integer;
begin
  i := ItemOf(Tree.FocusedNode);
  if (i < 0) or (FPlan.Items[i].Dst = '') then
    Exit;
  if PathExists(FPlan.Items[i].Dst) then
    RevealInExplorer(FPlan.Items[i].Dst)
  else if DirectoryExists(ExtractFileDir(FPlan.Items[i].Dst)) then
    ShellOpen(ExtractFileDir(FPlan.Items[i].Dst));
end;

procedure TOrgPanel.MiCopyPath(Sender: TObject);
var
  n: PVirtualNode;
  i: Integer;
  L: TStringList;
begin
  L := TStringList.Create;
  try
    n := Tree.GetFirstSelected;
    while n <> nil do
    begin
      i := ItemOf(n);
      if i >= 0 then
        L.Add(FPlan.Items[i].Src);
      n := Tree.GetNextSelected(n);
    end;
    if L.Count > 0 then
      Clipboard.AsText := TrimRight(L.Text);
  finally
    L.Free;
  end;
end;

end.
