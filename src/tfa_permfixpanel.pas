{ tFolderAudit – thẻ Công cụ › Sao lưu & sửa quyền (NTFS; Linux: ACL POSIX).
  Sao lưu quyền (.tfaacl + .icacls – khôi phục được bằng icacls kể cả máy không có tFA) · Khôi phục quyền (so sánh trước, chỉ áp mục
  khác, sang gốc khác được) · Sửa quyền (bật kế thừa, đặt lại theo thư mục cha, xoá tài khoản không xác định, nhận quyền sở hữu –
  Chạy thử trước, luôn tự sao lưu, Hoàn tác = khôi phục bản tự sao lưu).
  Miễn phí: sao lưu / khôi phục, sửa riêng một thư mục. PRO (pfPermFix): sửa cả cây con / đặt lại quyền, lịch sao lưu quyền. Lõi: tfa_permfix. }
unit tfa_permfixpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms,
  tfa_profiles, tfa_ui, tfa_subnav, tfa_permfix;

type
  TPermJob = (pjBackup, pjDiff, pjRestore, pjPlan, pjFix);

  TPermThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Job: TPermJob;
    Root, F, Target, BackupFile, Err: string;
    Files, Sacl, Owner, Tree, Ok: Boolean;
    Op: TPermFixOp;
    Count: Integer;
    Changes: TPermChangeArray;
  end;

  TPermFixPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FThread, FOld: TPermThread;
    FOnSchedule: TNotifyEvent;
    Nav: TTfaSubNav;
    PgB, PgR, PgF: TPanel;
    // Sao lưu
    EdBRoot, EdBOut: TEdit;
    ChkBFiles, ChkBSacl: TCheckBox;
    BtnBRoot, BtnBOut, BtnBackup, BtnBSched: TTfaButton;
    LblB: TLabel;
    LvB: TListView;
    // Khôi phục
    EdRFile, EdRTarget: TEdit;
    ChkROwner: TCheckBox;
    BtnRFile, BtnRTarget, BtnDiff, BtnRestore: TTfaButton;
    LblR: TLabel;
    LvR: TListView;
    // Sửa quyền
    EdFRoot: TEdit;
    CbOp: TComboBox;
    ChkTree: TCheckBox;
    BtnFRoot, BtnPlan, BtnFix, BtnUndo: TTfaButton;
    LblF, LblOpHelp: TLabel;
    LvF: TListView;
    function Row(P: TWinControl; Y: Integer; const Cap: string; out Ed: TEdit; out Btn: TTfaButton;
      AClick: TNotifyEvent): Integer;
    procedure BuildUI;
    procedure Start(T: TPermThread);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure ShowChanges(LV: TListView; const C: TPermChangeArray);
    procedure FillBackups;
    procedure BRootClick(Sender: TObject);
    procedure BOutClick(Sender: TObject);
    procedure BackupClick(Sender: TObject);
    procedure BSchedClick(Sender: TObject);
    procedure BListDbl(Sender: TObject);
    procedure RFileClick(Sender: TObject);
    procedure RTargetClick(Sender: TObject);
    procedure DiffClick(Sender: TObject);
    procedure RestoreClick(Sender: TObject);
    procedure FRootClick(Sender: TObject);
    procedure OpChange(Sender: TObject);
    procedure TreeClick(Sender: TObject);
    procedure PlanClick(Sender: TObject);
    procedure FixClick(Sender: TObject);
    procedure UndoClick(Sender: TObject);
    procedure SetBusy(B: Boolean);
    function CurOp: TPermFixOp;
    function NeedPro: Boolean;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Activated;
    procedure SetRoot(const P: string);
    procedure StopAndWait;
    { mở sẵn thẻ Sửa quyền cho một thư mục (từ thẻ Phân quyền) }
    procedure FixFolder(const P: string; Op: TPermFixOp);
    procedure ShowBackupPage;
    property OnSchedule: TNotifyEvent read FOnSchedule write FOnSchedule;
  end;

implementation

uses
  Math, StrUtils, tfa_i18n, tfa_fmt, tfa_pro, tfa_proform, tfa_brand, tfa_services;

type
  { giữ việc sao lưu / so sánh / khôi phục / sửa quyền đang chạy + kết quả lần gần nhất khi dựng lại cửa sổ chính }
  TPermFixPark = class(TSvcThreadPark)
    Old: TThread;   // lần đã xong – hiện lại kết quả (danh sách thay đổi, dòng trạng thái)
    destructor Destroy; override;
  end;

const
  PARK_PERMFIX = 'permfixpanel';  {noi18n}

destructor TPermFixPark.Destroy;
begin
  inherited Destroy;   // sửa quyền không dừng giữa chừng – chờ xong
  Old.Free;
end;


procedure TPermThread.Execute;
begin
  try
    case Job of
      pjBackup: Ok := PermBackup(Root, F, Files, Sacl, Count, Err);
      pjDiff: Ok := PermDiff(F, Target, Owner, Changes, Err);
      pjRestore: Ok := PermRestore(F, Target, Owner, Count, Err);
      pjPlan: Ok := PermFix(Root, Op, Tree, True, Changes, BackupFile, Err);
      pjFix: Ok := PermFix(Root, Op, Tree, False, Changes, BackupFile, Err);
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

function MkLv(AOwner: TComponent; AParent: TWinControl): TListView;
begin
  Result := TListView.Create(AOwner);
  Result.Parent := AParent;
  Result.ViewStyle := vsReport;
  Result.ReadOnly := True;
  Result.RowSelect := True;
  Result.BorderStyle := bsNone;
  Result.Align := alBottom;
end;

procedure AddCol(LV: TListView; const Cap: string; W: Integer);
begin
  with LV.Columns.Add do
  begin
    Caption := Cap;
    Width := W;
  end;
end;

function MkLbl(AParent: TWinControl; const Cap: string; X, Y, W: Integer): TLabel;
begin
  Result := TLabel.Create(AParent);
  Result.Parent := AParent;
  Result.ShowAccelChar := False;
  Result.Caption := Cap;
  Result.SetBounds(X, Y, W, S(20));
end;

function MkChk(AParent: TWinControl; const Cap: string; X, Y, W: Integer): TCheckBox;
begin
  Result := TCheckBox.Create(AParent);
  Result.Parent := AParent;
  Result.Caption := Cap;
  Result.ShowHint := True;
  Result.SetBounds(X, Y, W, S(22));
end;

constructor TPermFixPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  BuildUI;
  TakeParked;
end;

procedure TPermFixPanel.TakeParked;
var
  pk: TPermFixPark;
  done: Boolean;
begin
  pk := TPermFixPark(SvcTake(PARK_PERMFIX));
  if pk = nil then
    Exit;
  try
    FThread := TPermThread(pk.Old);   // hiện lại kết quả lần đã xong theo ngôn ngữ mới
    pk.Old := nil;
    if FThread <> nil then
    begin
      FThread.OnTerminate := nil;
      ThreadDone(FThread);
    end;
    FThread := TPermThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  if FThread <> nil then
  begin
    SetBusy(True);
    if done then
      ThreadDone(FThread);
  end;
end;

destructor TPermFixPanel.Destroy;
var
  pk: TPermFixPark;
begin
  if SvcRebuilding then
  begin
    pk := TPermFixPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    pk.Old := FOld;
    FOld := nil;
    SvcPark(PARK_PERMFIX, pk);
    if Screen.Cursor = crAppStart then
      Screen.Cursor := crDefault;
  end;
  StopAndWait;
  FOld.Free;
  inherited Destroy;
end;

procedure TPermFixPanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    FThread.OnTerminate := nil;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

{ một hàng: nhãn · ô (giãn theo bề ngang) · nút chọn; trả Y hàng kế }
function TPermFixPanel.Row(P: TWinControl; Y: Integer; const Cap: string; out Ed: TEdit; out Btn: TTfaButton;
  AClick: TNotifyEvent): Integer;
begin
  MkLbl(P, Cap, S(14), Y + S(5), S(170));
  Ed := TEdit.Create(Self);
  Ed.Parent := P;
  Ed.SetBounds(S(186), Y, P.ClientWidth - S(186) - S(56), S(28));
  Ed.Anchors := [akLeft, akTop, akRight];
  Btn := MkBtn(P, bkLight, '', 'folder-open', AClick);
  Btn.SetBounds(P.ClientWidth - S(48), Y - S(1), S(34), S(30));
  Btn.Anchors := [akTop, akRight];
  Result := Y + S(38);
end;

procedure TPermFixPanel.BuildUI;
var
  y: Integer;
  lb: TLabel;
begin
  Nav := TTfaSubNav.CreateNav(Self, Self, False);
  PgB := Nav.AddPage(_('Sao lưu quyền'), 'archive');
  PgR := Nav.AddPage(_('Khôi phục quyền'), 'undo-2');
  PgF := Nav.AddPage(_('Sửa quyền'), 'wrench');
  Nav.SetHint(PgB, _('Lưu chủ sở hữu + danh sách quyền (ACL) của cả cây thư mục vào tệp – để khôi phục khi bị sửa nhầm, sang máy chủ mới'));
  Nav.SetHint(PgF, _('Bật lại kế thừa, đặt lại quyền theo thư mục cha, xoá tài khoản không xác định, nhận quyền sở hữu'));
  PgB.Width := S(900);
  PgR.Width := S(900);
  PgF.Width := S(900);

  // ── Sao lưu quyền
  y := Row(PgB, S(12), _('Thư mục'), EdBRoot, BtnBRoot, @BRootClick);
  y := Row(PgB, y, _('Lưu vào tệp'), EdBOut, BtnBOut, @BOutClick);
  BtnBOut.Icon := 'save';
  EdBOut.TextHint := _('để trống = thư mục sao lưu quyền của tFolderAudit');
  ChkBFiles := MkChk(PgB, _('Cả file (chậm hơn – thường chỉ cần thư mục)'), S(186), y, S(330));
  ChkBSacl := MkChk(PgB, _('Kèm nhật ký kiểm soát (SACL) – cần Quyền quản trị'), S(524), y, S(380));
  {$IFNDEF WINDOWS}
  ChkBSacl.Visible := False;
  {$ENDIF}
  y := y + S(32);
  BtnBackup := MkBtn(PgB, bkPrimary, _('Sao lưu quyền'), 'archive', @BackupClick);
  BtnBackup.SetBounds(S(186), y, BtnBackup.Width, S(30));
  BtnBSched := MkBtn(PgB, bkLight, _('Đặt lịch…') + ProSuffix, 'calendar-clock', @BSchedClick);
  BtnBSched.Hint := _('Tự sao lưu quyền theo lịch (giữ nhiều bản) – để so sánh, khôi phục khi quyền bị đổi');
  BtnBSched.SetBounds(BtnBackup.Left + BtnBackup.Width + S(8), y, BtnBSched.Width, S(30));
  y := y + S(38);
  LblB := MkLbl(PgB, '', S(14), y, S(860));
  LblB.Anchors := [akLeft, akTop, akRight];
  LblB.WordWrap := True;
  LblB.Height := S(40);
  {$IFDEF WINDOWS}
  LblB.Caption := _('Tạo 2 tệp: .tfaacl (tFolderAudit đọc, so sánh, khôi phục) và .icacls (khôi phục được bằng lệnh icacls trên máy không có tFolderAudit).');
  {$ELSE}
  LblB.Caption := _('Linux: lưu ACL POSIX bằng getfacl (khôi phục bằng setfacl --restore).');
  {$ENDIF}
  LblB.Font.Color := ClrMuted;
  lb := MkLbl(PgB, _('Bản sao lưu gần đây (bấm đúp để khôi phục)'), S(14), y + S(44), S(500));
  lb.Font.Style := [fsBold];
  LvB := MkLv(Self, PgB);
  LvB.Align := alNone;
  LvB.Anchors := [akLeft, akTop, akRight, akBottom];
  LvB.SetBounds(0, y + S(70), PgB.ClientWidth, Max(S(100), PgB.ClientHeight - y - S(70)));
  AddCol(LvB, _('Tệp'), S(360));
  AddCol(LvB, _('Thư mục gốc'), S(360));
  AddCol(LvB, _('Lúc'), S(150));
  LvB.OnDblClick := @BListDbl;

  // ── Khôi phục quyền
  y := Row(PgR, S(12), _('Bản sao lưu'), EdRFile, BtnRFile, @RFileClick);
  EdRFile.TextHint := '.tfaacl';
  y := Row(PgR, y, _('Khôi phục vào'), EdRTarget, BtnRTarget, @RTargetClick);
  EdRTarget.TextHint := _('để trống = đúng thư mục trong bản sao lưu (đổi khi đã chuyển dữ liệu sang máy / ổ khác)');
  ChkROwner := MkChk(PgR, _('Khôi phục cả chủ sở hữu'), S(186), y, S(300));
  y := y + S(32);
  BtnDiff := MkBtn(PgR, bkLight, _('So sánh với hiện tại'), 'git-compare', @DiffClick);
  BtnDiff.SetBounds(S(186), y, BtnDiff.Width, S(30));
  BtnRestore := MkBtn(PgR, bkPrimary, _('Khôi phục quyền…'), 'undo-2', @RestoreClick);
  BtnRestore.SetBounds(BtnDiff.Left + BtnDiff.Width + S(8), y, BtnRestore.Width, S(30));
  y := y + S(38);
  LblR := MkLbl(PgR, _('So sánh trước để xem mục nào đã khác bản sao lưu – khôi phục chỉ áp các mục đó.'), S(14), y, S(860));
  LblR.Anchors := [akLeft, akTop, akRight];
  LblR.Font.Color := ClrMuted;
  LvR := MkLv(Self, PgR);
  LvR.Top := y + S(28);
  LvR.Height := PgR.Height - LvR.Top;
  LvR.Align := alNone;
  LvR.Anchors := [akLeft, akTop, akRight, akBottom];
  LvR.SetBounds(0, y + S(28), PgR.ClientWidth, Max(S(100), PgR.ClientHeight - y - S(28)));
  AddCol(LvR, _('Thư mục / file'), S(420));
  AddCol(LvR, _('Hiện tại'), S(260));
  AddCol(LvR, _('Trong bản sao lưu'), S(260));
  AddCol(LvR, _('Ghi chú'), S(220));

  // ── Sửa quyền
  y := Row(PgF, S(12), _('Thư mục'), EdFRoot, BtnFRoot, @FRootClick);
  MkLbl(PgF, _('Sửa'), S(14), y + S(5), S(170));
  CbOp := TComboBox.Create(Self);
  CbOp.Parent := PgF;
  CbOp.Style := csDropDownList;
  CbOp.Items.Add(PermFixOpName(pfoInherit));
  CbOp.Items.Add(PermFixOpName(pfoReset));
  CbOp.Items.Add(PermFixOpName(pfoOrphans));
  CbOp.Items.Add(PermFixOpName(pfoTakeOwn));
  CbOp.ItemIndex := 0;
  CbOp.OnChange := @OpChange;
  CbOp.SetBounds(S(186), y, S(420), S(28));
  ChkTree := MkChk(PgF, _('Cả thư mục con') + ProSuffix, S(620), y + S(3), S(260));
  ChkTree.OnChange := @TreeClick;
  y := y + S(36);
  LblOpHelp := MkLbl(PgF, '', S(186), y, S(700));
  LblOpHelp.Anchors := [akLeft, akTop, akRight];
  LblOpHelp.WordWrap := True;
  LblOpHelp.Height := S(40);
  LblOpHelp.Font.Color := ClrMuted;
  y := y + S(44);
  BtnPlan := MkBtn(PgF, bkLight, _('Chạy thử'), 'eye', @PlanClick);
  BtnPlan.Hint := _('Liệt kê mục sẽ thay đổi – chưa sửa gì');
  BtnPlan.SetBounds(S(186), y, BtnPlan.Width, S(30));
  BtnFix := MkBtn(PgF, bkPrimary, _('Sửa quyền…'), 'wrench', @FixClick);
  BtnFix.Hint := _('Tự sao lưu quyền hiện tại trước khi sửa – hoàn tác được');
  BtnFix.SetBounds(BtnPlan.Left + BtnPlan.Width + S(8), y, BtnFix.Width, S(30));
  BtnUndo := MkBtn(PgF, bkLight, _('Hoàn tác lần sửa trước'), 'undo-2', @UndoClick);
  BtnUndo.SetBounds(BtnFix.Left + BtnFix.Width + S(8), y, BtnUndo.Width, S(30));
  y := y + S(38);
  LblF := MkLbl(PgF, '', S(14), y, S(860));
  LblF.Anchors := [akLeft, akTop, akRight];
  LvF := MkLv(Self, PgF);
  LvF.Align := alNone;
  LvF.Anchors := [akLeft, akTop, akRight, akBottom];
  LvF.SetBounds(0, y + S(28), PgF.ClientWidth, Max(S(100), PgF.ClientHeight - y - S(28)));
  AddCol(LvF, _('Thư mục / file'), S(440));
  AddCol(LvF, _('Trước'), S(300));
  AddCol(LvF, _('Sau'), S(220));
  AddCol(LvF, _('Ghi chú'), S(220));
  {$IFNDEF WINDOWS}
  LblF.Caption := _('Sửa quyền chỉ có trên Windows (NTFS). Linux: dùng sao lưu / khôi phục (getfacl / setfacl).');
  BtnPlan.Enabled := False;
  BtnFix.Enabled := False;
  {$ENDIF}
  OpChange(nil);
  EdBRoot.Text := FSettings.VStr('permfix.root', '');
  EdFRoot.Text := EdBRoot.Text;
  EdRFile.Text := FSettings.VStr('permfix.last', '');
end;

procedure TPermFixPanel.SetRoot(const P: string);
begin
  EdBRoot.Text := P;
  EdFRoot.Text := P;
end;

procedure TPermFixPanel.Activated;
begin
  FillBackups;
  BtnUndo.Enabled := FileExists(FSettings.VStr('permfix.undo', ''));
end;

procedure TPermFixPanel.ShowBackupPage;
begin
  Nav.ActivePage := PgB;
end;

procedure TPermFixPanel.FixFolder(const P: string; Op: TPermFixOp);
begin
  Nav.ActivePage := PgF;
  EdFRoot.Text := P;
  CbOp.ItemIndex := Ord(Op);
  OpChange(nil);
  LvF.Items.Clear;
end;

function TPermFixPanel.CurOp: TPermFixOp;
begin
  Result := TPermFixOp(Max(0, CbOp.ItemIndex));
end;

procedure TPermFixPanel.OpChange(Sender: TObject);
begin
  case CurOp of
    pfoInherit: LblOpHelp.Caption := _('Thư mục đang "chặn kế thừa" (quyền riêng, không nhận quyền từ thư mục cha) → bật lại kế thừa, giữ quyền ghi trực tiếp.');
    pfoReset: LblOpHelp.Caption := _('Mọi thư mục con & file bên trong bỏ quyền ghi trực tiếp, chỉ nhận quyền từ thư mục đang chọn (như icacls /reset /t). Luôn cả cây – PRO.');
    pfoOrphans: LblOpHelp.Caption := _('Bỏ quyền cấp cho tài khoản đã bị xoá (hiện dạng S-1-5-21-… "Tài khoản không xác định").');
    pfoTakeOwn: LblOpHelp.Caption := _('Chủ sở hữu → nhóm Administrators và cấp Toàn quyền cho Administrators – khi bị "Access denied" kể cả với quản trị (như takeown + icacls /grant). Cần Quyền quản trị.');
  end;
end;

function TPermFixPanel.NeedPro: Boolean;
begin
  Result := ChkTree.Checked or (CurOp = pfoReset);
end;

procedure TPermFixPanel.TreeClick(Sender: TObject);
begin
  if ChkTree.Checked and ChkTree.Focused and not ProAllowed(pfPermFix) then
  begin
    ChkTree.Checked := False;
    ProLockedDlg(pfPermFix);
  end;
end;

procedure TPermFixPanel.SetBusy(B: Boolean);
begin
  BtnBackup.Enabled := not B;
  BtnDiff.Enabled := not B;
  BtnRestore.Enabled := not B;
  {$IFDEF WINDOWS}
  BtnPlan.Enabled := not B;
  BtnFix.Enabled := not B;
  {$ENDIF}
  if B then
    Screen.Cursor := crAppStart
  else
    Screen.Cursor := crDefault;
end;

procedure TPermFixPanel.Start(T: TPermThread);
begin
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  FThread := T;
  T.FreeOnTerminate := False;
  T.OnTerminate := @ThreadDone;
  SetBusy(True);
  T.Start;
end;

procedure TPermFixPanel.ShowChanges(LV: TListView; const C: TPermChangeArray);
var
  x: TPermChange;
  it: TListItem;
begin
  LV.Items.BeginUpdate;
  try
    LV.Items.Clear;
    for x in C do
    begin
      it := LV.Items.Add;
      it.Caption := x.Path;
      it.SubItems.Add(x.Before);
      it.SubItems.Add(x.After);
      it.SubItems.Add(x.Note);
      if LV.Items.Count >= 5000 then
        Break;
    end;
  finally
    LV.Items.EndUpdate;
  end;
end;

procedure TPermFixPanel.ThreadDone(Sender: TObject);
var
  t: TPermThread;
begin
  t := FThread;
  FOld := t;
  FThread := nil;
  SetBusy(False);
  case t.Job of
    pjBackup:
      if t.Ok then
      begin
        FSettings.SetV('permfix.last', t.F);
        EdRFile.Text := t.F;
        LblB.Font.Color := ClrOk;
        LblB.Caption := Format(_('✔ Đã sao lưu quyền của %s mục vào %s'), [FmtInt(t.Count), t.F]) +
          IfThen(t.Err <> '', '  (' + _('bỏ qua: ') + t.Err + ')', '');
        FillBackups;
      end
      else
      begin
        LblB.Font.Color := ClrDanger;
        LblB.Caption := t.Err;
      end;
    pjDiff:
      begin
        ShowChanges(LvR, t.Changes);
        if not t.Ok then
        begin
          LblR.Font.Color := ClrDanger;
          LblR.Caption := t.Err;
        end
        else if Length(t.Changes) = 0 then
        begin
          LblR.Font.Color := ClrOk;
          LblR.Caption := _('✔ Quyền hiện tại giống bản sao lưu – không có gì để khôi phục.');
        end
        else
        begin
          LblR.Font.Color := ClrWarn;
          LblR.Caption := Format(_('%s mục khác bản sao lưu.'), [FmtInt(Length(t.Changes))]);
        end;
      end;
    pjRestore:
      begin
        LblR.Font.Color := IfThen(t.Ok and (t.Err = ''), ClrOk, ClrWarn);
        LblR.Caption := Format(_('Đã khôi phục quyền %s mục.'), [FmtInt(t.Count)]) + IfThen(t.Err <> '', '  ' + t.Err, '');
        LvR.Items.Clear;
      end;
    pjPlan, pjFix:
      begin
        ShowChanges(LvF, t.Changes);
        if not t.Ok then
        begin
          LblF.Font.Color := ClrDanger;
          LblF.Caption := t.Err;
        end
        else if t.Job = pjPlan then
        begin
          LblF.Font.Color := IfThen(Length(t.Changes) > 0, ClrWarn, ClrOk);
          if Length(t.Changes) = 0 then
            LblF.Caption := _('✔ Không có mục nào cần sửa.')
          else
            LblF.Caption := Format(_('Chạy thử: %s mục sẽ thay đổi (chưa sửa gì).'), [FmtInt(Length(t.Changes))]);
        end
        else
        begin
          if t.BackupFile <> '' then
            FSettings.SetV('permfix.undo', t.BackupFile);
          BtnUndo.Enabled := FileExists(t.BackupFile);
          LblF.Font.Color := ClrOk;
          LblF.Caption := Format(_('✔ Đã sửa %s mục. Bản sao lưu trước khi sửa: %s'), [FmtInt(Length(t.Changes)), t.BackupFile]);
          FillBackups;
        end;
      end;
  end;
end;

procedure PickDir(Ed: TEdit; const Title: string);
var
  d: TSelectDirectoryDialog;
begin
  d := TSelectDirectoryDialog.Create(nil);
  try
    d.Title := Title;
    if DirectoryExists(Ed.Text) then
      d.InitialDir := Ed.Text;
    if d.Execute then
      Ed.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TPermFixPanel.BRootClick(Sender: TObject);
begin
  PickDir(EdBRoot, _('Chọn thư mục cần sao lưu quyền'));
end;

procedure TPermFixPanel.RTargetClick(Sender: TObject);
begin
  PickDir(EdRTarget, _('Khôi phục quyền vào thư mục'));
end;

procedure TPermFixPanel.FRootClick(Sender: TObject);
begin
  PickDir(EdFRoot, _('Chọn thư mục cần sửa quyền'));
end;

procedure TPermFixPanel.BOutClick(Sender: TObject);
var
  d: TSaveDialog;
begin
  d := TSaveDialog.Create(nil);
  try
    d.Filter := _('Sao lưu quyền') + ' (*.tfaacl)|*.tfaacl';
    d.DefaultExt := 'tfaacl';
    d.Options := d.Options + [ofOverwritePrompt];
    if d.Execute then
      EdBOut.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TPermFixPanel.RFileClick(Sender: TObject);
var
  d: TOpenDialog;
begin
  d := TOpenDialog.Create(nil);
  try
    d.Filter := _('Sao lưu quyền') + ' (*.tfaacl)|*.tfaacl|' + _('Mọi tệp') + '|*';
    d.InitialDir := PermBackupDir;
    if d.Execute then
      EdRFile.Text := d.FileName;
  finally
    d.Free;
  end;
end;

procedure TPermFixPanel.BackupClick(Sender: TObject);
var
  t: TPermThread;
  root, f: string;
begin
  if FThread <> nil then
    Exit;
  root := NormDir(Trim(EdBRoot.Text));
  if not DirectoryExists(root) then
  begin
    MessageDlg(AppName, _('Chọn thư mục cần sao lưu quyền.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  f := Trim(EdBOut.Text);
  if f = '' then
    f := PermBackupDir + FormatDateTime('yyyymmdd-hhnnss', Now) + '_' + SafeFileName(ExtractFileName(root)) + '.tfaacl';
  FSettings.SetV('permfix.root', root);
  t := TPermThread.Create(True);
  t.Job := pjBackup;
  t.Root := root;
  t.F := f;
  t.Files := ChkBFiles.Checked;
  t.Sacl := ChkBSacl.Checked;
  LblB.Font.Color := ClrText;
  LblB.Caption := Format(_('Đang sao lưu quyền %s…'), [root]);
  Start(t);
end;

procedure TPermFixPanel.BSchedClick(Sender: TObject);
begin
  if not ProAllowed(pfPermFix) then
  begin
    ProLockedDlg(pfPermFix);
    Exit;
  end;
  FSettings.SetV('permfix.root', NormDir(Trim(EdBRoot.Text)));
  if Assigned(FOnSchedule) then
    FOnSchedule(Self);
end;

procedure TPermFixPanel.FillBackups;
var
  sr: TSearchRec;
  l: TStringList;
  i: Integer;
  it: TListItem;
  root, s: string;
  h: TextFile;
begin
  l := TStringList.Create;
  try
    if SysUtils.FindFirst(PermBackupDir + '*.tfaacl', faAnyFile, sr) = 0 then
    begin
      repeat
        l.Add(FormatDateTime('yyyymmddhhnnss', FileDateToDateTime(sr.Time)) + #9 + sr.Name);
      until SysUtils.FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
    end;
    l.Sort;
    LvB.Items.BeginUpdate;
    try
      LvB.Items.Clear;
      for i := l.Count - 1 downto Max(0, l.Count - 200) do
      begin
        s := Copy(l[i], Pos(#9, l[i]) + 1, MaxInt);
        root := '';
        try
          AssignFile(h, PermBackupDir + s);
          Reset(h);
          try
            while not EOF(h) and (root = '') do
            begin
              ReadLn(h, root);
              if Pos('#root ', root) = 1 then
                root := Copy(root, 7, MaxInt)
              else if Pos('root=', root) > 0 then
                root := Copy(root, Pos('root=', root) + 5, MaxInt)
              else if (root <> '') and (root[1] <> '#') then
                Break
              else
                root := '';
            end;
          finally
            CloseFile(h);
          end;
        except
          root := '';
        end;
        it := LvB.Items.Add;
        it.Caption := s;
        it.SubItems.Add(root);
        it.SubItems.Add(FmtDate(FileDateToDateTime(FileAge(PermBackupDir + s))));
      end;
    finally
      LvB.Items.EndUpdate;
    end;
  finally
    l.Free;
  end;
end;

procedure TPermFixPanel.BListDbl(Sender: TObject);
begin
  if LvB.Selected = nil then
    Exit;
  EdRFile.Text := PermBackupDir + LvB.Selected.Caption;
  EdRTarget.Text := '';
  Nav.ActivePage := PgR;
  DiffClick(nil);
end;

procedure TPermFixPanel.DiffClick(Sender: TObject);
var
  t: TPermThread;
begin
  if FThread <> nil then
    Exit;
  if not FileExists(Trim(EdRFile.Text)) then
  begin
    MessageDlg(AppName, _('Chọn tệp sao lưu quyền (.tfaacl).'), mtInformation, [mbOK], 0);
    Exit;
  end;
  t := TPermThread.Create(True);
  t.Job := pjDiff;
  t.F := Trim(EdRFile.Text);
  t.Target := Trim(EdRTarget.Text);
  t.Owner := ChkROwner.Checked;
  LblR.Font.Color := ClrText;
  LblR.Caption := _('Đang so sánh…');
  Start(t);
end;

procedure TPermFixPanel.RestoreClick(Sender: TObject);
var
  t: TPermThread;
begin
  if FThread <> nil then
    Exit;
  if not FileExists(Trim(EdRFile.Text)) then
  begin
    MessageDlg(AppName, _('Chọn tệp sao lưu quyền (.tfaacl).'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if MessageDlg(_('Khôi phục quyền'), Format(_('Khôi phục quyền theo bản sao lưu %s%s?%sChỉ các mục khác bản sao lưu được ghi lại; mỗi mục ghi vào nhật ký.'),
    [ExtractFileName(EdRFile.Text), IfThen(Trim(EdRTarget.Text) <> '', ' → ' + Trim(EdRTarget.Text), ''),
    LineEnding + LineEnding]), mtConfirmation, [mbYes, mbCancel], 0, mbCancel) <> mrYes then
    Exit;
  t := TPermThread.Create(True);
  t.Job := pjRestore;
  t.F := Trim(EdRFile.Text);
  t.Target := Trim(EdRTarget.Text);
  t.Owner := ChkROwner.Checked;
  LblR.Font.Color := ClrText;
  LblR.Caption := _('Đang khôi phục quyền…');
  Start(t);
end;

procedure TPermFixPanel.PlanClick(Sender: TObject);
var
  t: TPermThread;
  root, e: string;
begin
  if FThread <> nil then
    Exit;
  root := NormDir(Trim(EdFRoot.Text));
  if not DirectoryExists(root) then
  begin
    MessageDlg(AppName, _('Chọn thư mục cần sửa quyền.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if NeedPro and not ProAllowed(pfPermFix) then
  begin
    ProLockedDlg(pfPermFix);
    Exit;
  end;
  e := PermProtectedPath(root, ChkTree.Checked or (CurOp = pfoReset));
  if e <> '' then
  begin
    MessageDlg(AppName, e, mtWarning, [mbOK], 0);
    Exit;
  end;
  t := TPermThread.Create(True);
  t.Job := pjPlan;
  if Sender = BtnFix then
    t.Job := pjFix;
  t.Root := root;
  t.Op := CurOp;
  t.Tree := ChkTree.Checked;
  LblF.Font.Color := ClrText;
  LblF.Caption := IfThen(t.Job = pjFix, _('Đang sao lưu rồi sửa quyền…'), _('Đang chạy thử…'));
  Start(t);
end;

procedure TPermFixPanel.FixClick(Sender: TObject);
var
  root: string;
begin
  root := NormDir(Trim(EdFRoot.Text));
  if not DirectoryExists(root) then
  begin
    MessageDlg(AppName, _('Chọn thư mục cần sửa quyền.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if MessageDlg(_('Sửa quyền'), Format(_('%s cho %s%s?%stFolderAudit tự sao lưu quyền hiện tại trước – hoàn tác bằng nút Hoàn tác lần sửa trước.'),
    [PermFixOpName(CurOp), root, IfThen(ChkTree.Checked or (CurOp = pfoReset), ' ' + _('và mọi thư mục con'), ''),
    LineEnding + LineEnding]), mtWarning, [mbYes, mbCancel], 0, mbCancel) <> mrYes then
    Exit;
  PlanClick(BtnFix);
end;

procedure TPermFixPanel.UndoClick(Sender: TObject);
var
  f: string;
begin
  f := FSettings.VStr('permfix.undo', '');
  if not FileExists(f) then
    Exit;
  EdRFile.Text := f;
  EdRTarget.Text := '';
  ChkROwner.Checked := True;
  Nav.ActivePage := PgR;
  DiffClick(nil);
  LblR.Caption := _('Bản sao lưu tự tạo trước lần sửa gần nhất – xem các mục khác rồi bấm Khôi phục quyền.');
end;

end.
