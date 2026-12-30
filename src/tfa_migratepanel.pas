{ tFolderAudit – thẻ Công cụ › Chuyển máy chủ file: 7 bước (Kiểm tra trước · Sao lưu quyền · Chép · Chép bù · Xác minh ·
  Chuyển chia sẻ · Biên bản), chạy từng bước, nhật ký, trạng thái lưu lại (làm tiếp hôm sau được). Kiểm tra trước miễn phí,
  các bước còn lại PRO (pfMigrate). Lõi: tfa_migrate. }
unit tfa_migratepanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms,
  tfa_profiles, tfa_ui, tfa_migrate;

type
  { danh sách dòng nhật ký: luồng chép thêm dòng, đồng hồ giao diện đọc – có khoá }
  TSafeLines = class(TStringList)
  private
    FLock: TRTLCriticalSection;
  public
    constructor Create;
    destructor Destroy; override;
    function Add(const S: string): Integer; override;
    function Since(From: Integer; Dest: TStrings): Integer;
  end;

  TMigThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Step: TMigStep;
    M: TMigState;
    Lines: TSafeLines;
    Cancel: Boolean;
    Ok: Boolean;
    Err: string;
    constructor Create;
    destructor Destroy; override;
  end;

  TMigratePanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FM: TMigState;
    FThread, FOld: TMigThread;
    FShown: Integer;
    EdSrc, EdDst: TEdit;
    BtnSrc, BtnDst, BtnRun, BtnStop, BtnReport: TTfaButton;
    Lv: TListView;
    Memo: TMemo;
    Tmr: TTimer;
    procedure BuildUI;
    procedure PickSrc(Sender: TObject);
    procedure PickDst(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure ReportClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure Tick(Sender: TObject);
    procedure ShowSteps;
    procedure LvDbl(Sender: TObject);
    function CurStep: TMigStep;
    procedure TakeParked;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Activated;
    procedure StopAndWait;
  end;

implementation

uses
  Math, StrUtils, LCLIntf, Clipbrd, tfa_i18n, tfa_fmt, tfa_brand, tfa_pro, tfa_proform, tfa_services;

type
  { giữ bước đang chạy (chép / chép bù / xác minh…) + nhật ký đang hiện khi dựng lại cửa sổ chính – tfa_services }
  TMigPark = class(TSvcThreadPark)
    M: TMigState;
    Log: string;
    Shown, Step: Integer;
    procedure StopThread; override;
    destructor Destroy; override;
  end;

const
  PARK_MIG = 'migratepanel';  {noi18n}

procedure TMigPark.StopThread;
begin
  TMigThread(Th).Cancel := True;
end;

destructor TMigPark.Destroy;
begin
  inherited Destroy;
  M.Diffs.Free;
end;


constructor TSafeLines.Create;
begin
  inherited Create;
  InitCriticalSection(FLock);
end;

destructor TSafeLines.Destroy;
begin
  DoneCriticalSection(FLock);
  inherited Destroy;
end;

function TSafeLines.Add(const S: string): Integer;
begin
  EnterCriticalSection(FLock);
  try
    Result := inherited Add(S);
  finally
    LeaveCriticalSection(FLock);
  end;
end;

function TSafeLines.Since(From: Integer; Dest: TStrings): Integer;
var
  i: Integer;
begin
  EnterCriticalSection(FLock);
  try
    for i := From to Count - 1 do
      Dest.Add(Strings[i]);
    Result := Count;
  finally
    LeaveCriticalSection(FLock);
  end;
end;

constructor TMigThread.Create;
begin
  inherited Create(True);
  FreeOnTerminate := False;
  Lines := TSafeLines.Create;
end;

destructor TMigThread.Destroy;
begin
  Lines.Free;
  inherited Destroy;
end;

procedure TMigThread.Execute;
var
  i: Integer;
begin
  try
    case Step of
      msCheck:
        begin
          Ok := MigPrecheck(M, Lines);
          for i := 0 to High(M.Checks) do
            Lines.Add(IfThen(M.Checks[i].Level = 2, '✖ ', IfThen(M.Checks[i].Level = 1, '⚠ ', '✔ ')) + M.Checks[i].Text);
        end;
      msPermBackup: Ok := MigPermBackup(M, Err);
      msCopy: Ok := MigCopy(M, False, Lines, @Cancel, Err);
      msDelta: Ok := MigCopy(M, True, Lines, @Cancel, Err);
      msVerify:
        begin
          Ok := MigVerify(M, @Cancel);
          if M.Diffs <> nil then
            for i := 0 to Min(M.Diffs.Count - 1, 300) do
              Lines.Add(M.Diffs[i]);
        end;
    end;
  except
    on E: Exception do
    begin
      Ok := False;
      Err := E.Message;
    end;
  end;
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

constructor TMigratePanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  BuildUI;
  if MigLoad(FM) then
  begin
    EdSrc.Text := FM.Src;
    EdDst.Text := FM.Dst;
  end;
  ShowSteps;
  TakeParked;
end;

{ dựng lại cửa sổ chính: nhận bước đang chạy + nhật ký }
procedure TMigratePanel.TakeParked;
var
  pk: TMigPark;
  done: Boolean;
begin
  pk := TMigPark(SvcTake(PARK_MIG));
  if pk = nil then
    Exit;
  try
    FM.Diffs.Free;
    FM := pk.M;
    pk.M.Diffs := nil;
    Memo.Lines.Text := pk.Log;
    FShown := pk.Shown;
    FThread := TMigThread(pk.Release(@ThreadDone, done));
    ShowSteps;
    if (pk.Step >= 0) and (pk.Step < Lv.Items.Count) then
      Lv.ItemIndex := pk.Step;
  finally
    pk.Free;
  end;
  if FThread <> nil then
  begin
    BtnRun.Enabled := False;
    BtnStop.Enabled := True;
    Tmr.Enabled := True;
    if done then
      ThreadDone(FThread);
  end;
end;

destructor TMigratePanel.Destroy;
var
  pk: TMigPark;
begin
  if SvcRebuilding then
  begin
    pk := TMigPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    pk.M := FM;
    FM.Diffs := nil;
    pk.Log := Memo.Lines.Text;
    pk.Shown := FShown;
    pk.Step := Lv.ItemIndex;
    SvcPark(PARK_MIG, pk);
  end;
  StopAndWait;
  FOld.Free;
  FM.Diffs.Free;
  inherited Destroy;
end;

procedure TMigratePanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    FThread.OnTerminate := nil;
    FThread.Cancel := True;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

procedure TMigratePanel.BuildUI;
var
  pTop, pBar: TPanel;
  st: TMigStep;
  it: TListItem;
  sp: TSplitter;

  procedure Lbl(const C: string; Y: Integer);
  begin
    with TLabel.Create(pTop) do
    begin
      Parent := pTop;
      Caption := C;
      SetBounds(S(14), Y + S(5), S(120), S(20));
    end;
  end;

begin
  pTop := TPanel.Create(Self);
  pTop.Parent := Self;
  pTop.Align := alTop;
  pTop.Height := S(86);
  pTop.BevelOuter := bvNone;
  pTop.Color := clWhite;
  Lbl(_('Nguồn'), S(10));
  EdSrc := TEdit.Create(pTop);
  EdSrc.Parent := pTop;
  EdSrc.TextHint := _('VD D:\Data hoặc \\fs-cu\Data');
  EdSrc.SetBounds(S(130), S(10), S(600), S(28));
  BtnSrc := MkBtn(pTop, bkLight, '', 'folder-open', @PickSrc);
  BtnSrc.SetBounds(S(736), S(9), S(34), S(30));
  Lbl(_('Đích'), S(46));
  EdDst := TEdit.Create(pTop);
  EdDst.Parent := pTop;
  EdDst.TextHint := _('VD \\fs-moi\E$\Data hoặc E:\Data');
  EdDst.SetBounds(S(130), S(46), S(600), S(28));
  BtnDst := MkBtn(pTop, bkLight, '', 'folder-open', @PickDst);
  BtnDst.SetBounds(S(736), S(45), S(34), S(30));

  pBar := TPanel.Create(Self);
  pBar.Parent := Self;
  pBar.Align := alTop;
  pBar.Top := S(90);
  pBar.Height := S(44);
  pBar.BevelOuter := bvNone;
  pBar.Color := clWhite;
  BtnRun := MkBtn(pBar, bkPrimary, _('Chạy bước đã chọn'), 'play', @RunClick);
  BtnRun.SetBounds(S(14), S(6), BtnRun.Width, S(32));
  BtnStop := MkBtn(pBar, bkLight, _('Dừng'), 'square', @StopClick);
  BtnStop.SetBounds(BtnRun.Left + BtnRun.Width + S(8), S(6), BtnStop.Width, S(32));
  BtnStop.Enabled := False;
  BtnReport := MkBtn(pBar, bkLight, _('Biên bản…') + ProSuffix, 'file-check', @ReportClick);
  BtnReport.SetBounds(BtnStop.Left + BtnStop.Width + S(8), S(6), BtnReport.Width, S(32));

  Lv := TListView.Create(Self);
  Lv.Parent := Self;
  Lv.Align := alTop;
  Lv.Top := S(140);
  Lv.Height := S(220);
  Lv.ViewStyle := vsReport;
  Lv.ReadOnly := True;
  Lv.RowSelect := True;
  Lv.HideSelection := False;
  Lv.BorderStyle := bsNone;
  Lv.OnDblClick := @LvDbl;
  with Lv.Columns.Add do begin Caption := '#'; Width := S(40); end;
  with Lv.Columns.Add do begin Caption := _('Bước'); Width := S(170); end;
  with Lv.Columns.Add do begin Caption := _('Lúc'); Width := S(140); end;
  with Lv.Columns.Add do begin Caption := _('Kết quả'); Width := S(700); end;
  for st in TMigStep do
  begin
    it := Lv.Items.Add;
    it.Caption := IntToStr(Ord(st) + 1);
    it.SubItems.Add(MigStepName(st) + IfThen(st > msCheck, ProSuffix, ''));
    it.SubItems.Add('');
    it.SubItems.Add('');
  end;
  Lv.ItemIndex := 0;
  sp := TSplitter.Create(Self);
  sp.Parent := Self;
  sp.Align := alTop;
  sp.Top := Lv.Top + Lv.Height + 1;
  Memo := TMemo.Create(Self);
  Memo.Parent := Self;
  Memo.Align := alClient;
  Memo.ReadOnly := True;
  Memo.ScrollBars := ssAutoBoth;
  Memo.WordWrap := True;
  Memo.Font.Name := 'Consolas';
  Memo.Lines.Text := _('Các bước: 1 Kiểm tra trước (chỉ đọc) → 2 Sao lưu quyền → 3 Chép (robocopy giữ quyền, chủ sở hữu, thời gian) → 4 Chép bù ngay trước khi chuyển (chỉ phần thay đổi, ngoài giờ làm việc) → 5 Xác minh số file, dung lượng, quyền → 6 Chuyển chia sẻ (lệnh tạo lại chia sẻ ở đích) → 7 Biên bản. Chọn bước rồi bấm Chạy (hoặc bấm đúp). Trạng thái được lưu – làm tiếp hôm sau được.');
  Tmr := TTimer.Create(Self);
  Tmr.Interval := 300;
  Tmr.Enabled := False;
  Tmr.OnTimer := @Tick;
end;

procedure TMigratePanel.Activated;
begin
end;

procedure TMigratePanel.ShowSteps;
var
  st: TMigStep;
begin
  for st in TMigStep do
    if Ord(st) < Lv.Items.Count then
    begin
      Lv.Items[Ord(st)].SubItems[1] := IfThen(FM.Done[st] > 0, FmtDate(FM.Done[st]), '');
      Lv.Items[Ord(st)].SubItems[2] := FM.Result[st];
    end;
end;

function TMigratePanel.CurStep: TMigStep;
begin
  Result := TMigStep(Max(0, Min(Ord(High(TMigStep)), Lv.ItemIndex)));
end;

procedure TMigratePanel.PickSrc(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    if d.Execute then
      EdSrc.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TMigratePanel.PickDst(Sender: TObject);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(Self);
  try
    if d.Execute then
      EdDst.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TMigratePanel.LvDbl(Sender: TObject);
begin
  RunClick(nil);
end;

procedure TMigratePanel.RunClick(Sender: TObject);
var
  st: TMigStep;
  t: TMigThread;
begin
  if FThread <> nil then
    Exit;
  st := CurStep;
  if (st > msCheck) and not ProAllowed(pfMigrate) then
  begin
    ProLockedDlg(pfMigrate);
    Exit;
  end;
  if not SameText(NormDir(EdSrc.Text), FM.Src) or not SameText(NormDir(EdDst.Text), FM.Dst) then
  begin
    FM.Diffs.Free;
    FM := Default(TMigState);
  end;
  FM.Src := NormDir(Trim(EdSrc.Text));
  FM.Dst := NormDir(Trim(EdDst.Text));
  if (FM.Src = '') or (FM.Dst = '') then
  begin
    MessageDlg(AppName, _('Chọn thư mục nguồn và thư mục đích.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  case st of
    msCutover:
      begin
        Memo.Lines.Text := MigCutoverScript(FM);
        Clipboard.AsText := Memo.Lines.Text;
        FM.Done[msCutover] := Now;
        FM.Result[msCutover] := _('đã tạo lệnh tạo lại chia sẻ (đã sao chép)');
        MigSave(FM);
        ShowSteps;
        Exit;
      end;
    msReport:
      begin
        ReportClick(nil);
        Exit;
      end;
    msCopy, msDelta:
      if MessageDlg(MigStepName(st), Format(_('Chép %s → %s?%sChép thêm / ghi đè file khác ở đích, không xoá gì ở nguồn.'),
        [FM.Src, FM.Dst, LineEnding + LineEnding]), mtConfirmation, [mbYes, mbCancel], 0, mbYes) <> mrYes then
        Exit;
  end;
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  t := TMigThread.Create;
  t.Step := st;
  t.M := FM;
  t.M.Diffs := nil;
  t.OnTerminate := @ThreadDone;
  FThread := t;
  FShown := 0;
  Memo.Lines.Clear;
  Memo.Lines.Add(Format(_('— %s…'), [MigStepName(st)]));
  BtnRun.Enabled := False;
  BtnStop.Enabled := True;
  Tmr.Enabled := True;
  t.Start;
end;

procedure TMigratePanel.Tick(Sender: TObject);
var
  n: Integer;
begin
  if FThread = nil then
    Exit;
  Memo.Lines.BeginUpdate;
  try
    n := FThread.Lines.Since(FShown, Memo.Lines);
    while Memo.Lines.Count > 3000 do
      Memo.Lines.Delete(0);
  finally
    Memo.Lines.EndUpdate;
  end;
  if n > FShown then
  begin
    FShown := n;
    Memo.SelStart := Length(Memo.Text);
  end;
end;

procedure TMigratePanel.StopClick(Sender: TObject);
begin
  if FThread <> nil then
    FThread.Cancel := True;
end;

procedure TMigratePanel.ThreadDone(Sender: TObject);
var
  t: TMigThread;
begin
  Tick(nil);
  t := FThread;
  FOld := t;
  FThread := nil;
  Tmr.Enabled := False;
  BtnRun.Enabled := True;
  BtnStop.Enabled := False;
  FM.Diffs.Free;
  FM := t.M;
  t.M.Diffs := nil;
  MigSave(FM);
  ShowSteps;
  Memo.Lines.Add(IfThen(t.Ok, '✔ ', '✖ ') + MigStepName(t.Step) + ': ' + IfThen(t.Err <> '', t.Err, FM.Result[t.Step]));
  if t.Ok and (Lv.ItemIndex < Lv.Items.Count - 1) then
    Lv.ItemIndex := Lv.ItemIndex + 1;
end;

procedure TMigratePanel.ReportClick(Sender: TObject);
var
  d: TSaveDialog;
begin
  if not ProAllowed(pfMigrate) then
  begin
    ProLockedDlg(pfMigrate);
    Exit;
  end;
  d := TSaveDialog.Create(Self);
  try
    d.Filter := 'HTML (*.html)|*.html';
    d.DefaultExt := 'html';
    d.FileName := 'bien-ban-chuyen-may-chu.html';
    if d.Execute then
    begin
      FM.Done[msReport] := Now;
      FM.Result[msReport] := d.FileName;
      MigReportHtml(FM, d.FileName);
      MigSave(FM);
      ShowSteps;
      OpenDocument(d.FileName);
    end;
  finally
    d.Free;
  end;
end;

end.
