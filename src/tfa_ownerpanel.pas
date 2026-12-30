{ tFolderAudit – thẻ Phân loại file › Theo chủ sở hữu: dung lượng của từng chủ sở hữu (Owner) file trong lần quét hiện tại.
  Đọc chủ sở hữu TỪNG FILE nên chạy nền theo yêu cầu (bấm Đọc chủ sở hữu); kết quả dùng chung bộ nhớ đệm với báo cáo
  (tfa_owners.ComputeOwners). Tài khoản không xác định (SID mồ côi) tô cam – sửa ở Phân quyền › Sao lưu & sửa quyền. }
unit tfa_ownerpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms,
  tfa_model, tfa_profiles, tfa_ui, tfa_owners;

type
  TGetRootFunc = function: TDirNode of object;

  TOwnerThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Root: TDirNode;
    R: TOwnerStats;
    Cancel: Boolean;   // True → dừng ở thư mục kế tiếp
  end;

  TOwnerPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FGetRoot: TGetRootFunc;
    FR: TOwnerStats;
    FRoot: TDirNode;
    FThread, FOld: TOwnerThread;
    FOnFixOrphans: TNotifyEvent;
    Bar: TPanel;
    BtnRun, BtnCsv, BtnFix: TTfaButton;
    LblInfo: TLabel;
    Lv: TListView;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure CsvClick(Sender: TObject);
    procedure FixClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure ShowResult;
    procedure LvDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
      var DefaultDraw: Boolean);
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings; AGetRoot: TGetRootFunc);
    destructor Destroy; override;
    procedure Activated;
    procedure Reset;
    procedure StopAndWait;
    function Busy: Boolean;
    property OnFixOrphans: TNotifyEvent read FOnFixOrphans write FOnFixOrphans;
  end;

implementation

uses
  Math, StrUtils, tfa_i18n, tfa_fmt, tfa_cost, tfa_diskpanel, tfa_sys, tfa_services;

type
  { giữ lần đọc chủ sở hữu đang chạy + kết quả đang xem khi dựng lại cửa sổ chính – tfa_services }
  TOwnerPark = class(TSvcThreadPark)
    R: TOwnerStats;
    Root: TDirNode;
    procedure StopThread; override;
  end;

const
  PARK_OWNER = 'ownerpanel';  {noi18n}

procedure TOwnerPark.StopThread;
begin
  TOwnerThread(Th).Cancel := True;
end;


procedure TOwnerThread.Execute;
begin
  try
    R := ComputeOwners(Root, 500, @Cancel);
  except
    R := Default(TOwnerStats);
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

constructor TOwnerPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings; AGetRoot: TGetRootFunc);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  FGetRoot := AGetRoot;
  BuildUI;
  TakeParked;
  ShowResult;
end;

procedure TOwnerPanel.TakeParked;
var
  pk: TOwnerPark;
  done: Boolean;
begin
  pk := TOwnerPark(SvcTake(PARK_OWNER));
  if pk = nil then
    Exit;
  try
    FR := pk.R;
    FRoot := pk.Root;
    FThread := TOwnerThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  if (FThread <> nil) and done then
    ThreadDone(FThread);
end;

destructor TOwnerPanel.Destroy;
var
  pk: TOwnerPark;
begin
  if SvcRebuilding then
  begin
    pk := TOwnerPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    pk.R := FR;
    pk.Root := FRoot;
    SvcPark(PARK_OWNER, pk);
  end;
  StopAndWait;
  FOld.Free;
  inherited Destroy;
end;

procedure TOwnerPanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    FThread.OnTerminate := nil;
    FThread.Cancel := True;   // dừng ở thư mục kế tiếp → không phải chờ đọc hết
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

function TOwnerPanel.Busy: Boolean;
begin
  Result := FThread <> nil;
end;

procedure TOwnerPanel.Reset;
begin
  StopAndWait;
  FR := Default(TOwnerStats);
  FRoot := nil;
  ShowResult;
end;

procedure TOwnerPanel.BuildUI;
begin
  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.Align := alTop;
  Bar.Height := S(44);
  Bar.BevelOuter := bvNone;
  Bar.Color := clWhite;
  Bar.OnResize := @LayoutBar;
  BtnRun := MkBtn(Bar, bkPrimary, _('Đọc chủ sở hữu'), 'user-search', @RunClick);
  BtnRun.Hint := _('Đọc chủ sở hữu (Owner) từng file trong lần quét – chậm với thư mục lớn / ổ mạng');
  BtnFix := MkBtn(Bar, bkLight, _('Sửa tài khoản không xác định…'), 'shield-check', @FixClick);
  BtnFix.Hint := _('Mở Phân quyền › Sao lưu & sửa quyền để nhận quyền sở hữu / xoá tài khoản không xác định (SID mồ côi)');
  BtnCsv := MkBtn(Bar, bkLight, _('Xuất CSV…'), 'file-down', @CsvClick);
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := Bar;
  LblInfo.ShowAccelChar := False;
  LblInfo.AutoSize := False;
  LblInfo.Layout := tlCenter;
  LblInfo.Font.Color := ClrText;
  Lv := TListView.Create(Self);
  Lv.Parent := Self;
  Lv.Align := alClient;
  Lv.ViewStyle := vsReport;
  Lv.ReadOnly := True;
  Lv.RowSelect := True;
  Lv.BorderStyle := bsNone;
  Lv.OnCustomDrawSubItem := @LvDraw;
  with Lv.Columns.Add do begin Caption := _('Chủ sở hữu'); Width := S(320); end;
  with Lv.Columns.Add do begin Caption := _('Dung lượng'); Width := S(110); Alignment := taRightJustify; end;
  with Lv.Columns.Add do begin Caption := '%'; Width := S(70); Alignment := taRightJustify; end;
  with Lv.Columns.Add do begin Caption := _('Số file'); Width := S(90); Alignment := taRightJustify; end;
  with Lv.Columns.Add do begin Caption := _('Chi phí/năm'); Width := S(120); Alignment := taRightJustify; end;
  with Lv.Columns.Add do begin Caption := _('Ghi chú'); Width := S(320); end;
end;

procedure TOwnerPanel.LayoutBar(Sender: TObject);
var
  y, x: Integer;
begin
  y := (Bar.Height - S(30)) div 2;
  BtnRun.SetBounds(S(10), y, BtnRun.Width, S(30));
  x := BtnRun.Left + BtnRun.Width + S(8);
  BtnFix.SetBounds(x, y, BtnFix.Width, S(30));
  BtnCsv.SetBounds(Bar.Width - S(10) - BtnCsv.Width, y, BtnCsv.Width, S(30));
  x := BtnFix.Left + BtnFix.Width + S(12);
  LblInfo.SetBounds(x, 0, Max(S(50), BtnCsv.Left - x - S(10)), Bar.Height);
end;

procedure TOwnerPanel.Activated;
var
  r: TDirNode;
begin
  r := nil;
  if Assigned(FGetRoot) then
    r := FGetRoot();
  if r <> FRoot then
  begin
    FR := Default(TOwnerStats);
    FRoot := nil;
    ShowResult;
  end;
end;

procedure TOwnerPanel.RunClick(Sender: TObject);
var
  r: TDirNode;
begin
  if FThread <> nil then
    Exit;
  r := nil;
  if Assigned(FGetRoot) then
    r := FGetRoot();
  if r = nil then
  begin
    LblInfo.Caption := _('Hãy quét một ổ đĩa / thư mục trước.');
    Exit;
  end;
  if (r.TotalFiles > 200000) and (MessageDlg(_('Dung lượng theo chủ sở hữu'),
    Format(_('Thư mục có %s file – đọc chủ sở hữu từng file có thể mất vài phút. Tiếp tục?'), [FmtInt(r.TotalFiles)]),
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  FreeAndNil(FOld);
  FRoot := r;
  FThread := TOwnerThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.Root := r;
  FThread.OnTerminate := @ThreadDone;
  BtnRun.Enabled := False;
  LblInfo.Caption := Format(_('Đang đọc chủ sở hữu của %s file…'), [FmtInt(r.TotalFiles)]);
  FThread.Start;
end;

procedure TOwnerPanel.ThreadDone(Sender: TObject);
begin
  FR := FThread.R;
  FOld := FThread;
  FThread := nil;
  ShowResult;
end;

procedure TOwnerPanel.ShowResult;
var
  i, orph: Integer;
  it: TListItem;
begin
  BtnRun.Enabled := FThread = nil;
  BtnCsv.Enabled := FR.Has;
  orph := 0;
  Lv.Items.BeginUpdate;
  try
    Lv.Items.Clear;
    if not FR.Has then
    begin
      if FThread = nil then
        LblInfo.Caption := _('Bấm Đọc chủ sở hữu để xem ai đang chiếm bao nhiêu dung lượng (theo chủ sở hữu file).');
      Exit;
    end;
    for i := 0 to High(FR.Rows) do
      with FR.Rows[i] do
      begin
        it := Lv.Items.Add;
        it.Caption := IfThen(Other, _('Khác'), Account);
        it.SubItems.Add(FmtSize(Size));
        it.SubItems.Add(FmtPct(IfThen(FR.TotalSize > 0, Size * 100.0 / FR.TotalSize, 0)));
        it.SubItems.Add(FmtInt(Files));
        it.SubItems.Add(IfThen(CostEnabled, CostText(Size, True)));
        it.SubItems.Add(IfThen(Orphan, _('Tài khoản không xác định (SID mồ côi) – không ai chịu trách nhiệm')));
        it.Data := Pointer(PtrInt(i));
        if Orphan then
          Inc(orph);
      end;
    LblInfo.Caption := Format(_('%d chủ sở hữu · %s file đọc được · %s file không đọc được · %s'),
      [Length(FR.Rows), FmtInt(FR.Checked), FmtInt(FR.Failed), FmtDuration(FR.ElapsedMs)]) +
      IfThen(orph > 0, ' · ' + Format(_('%d tài khoản không xác định'), [orph]));
  finally
    Lv.Items.EndUpdate;
  end;
  BtnFix.Enabled := orph > 0;
end;

procedure TOwnerPanel.LvDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
  var DefaultDraw: Boolean);
var
  k: PtrInt;
begin
  DefaultDraw := True;
  k := PtrInt(Item.Data);
  if FR.Has and (k >= 0) and (k <= High(FR.Rows)) and FR.Rows[k].Orphan then
    Sender.Canvas.Font.Color := ClrWarn
  else
    Sender.Canvas.Font.Color := ClrText;
end;

procedure TOwnerPanel.CsvClick(Sender: TObject);
var
  fn: string;
begin
  if not FR.Has or not AskSave(Self, FSettings, _('Xuất dung lượng theo chủ sở hữu'), _('CSV (Excel)|*.csv'), 'csv',
    _('ChuSoHuu') + '_' + FormatDateTime('yyyymmdd-hhnn', Now), fn) then
    Exit;
  WriteOwnersCsv(FR, fn, ';');
  if FSettings.OpenAfter then
    ShellOpen(fn);
end;

procedure TOwnerPanel.FixClick(Sender: TObject);
begin
  if Assigned(FOnFixOrphans) then
    FOnFixOrphans(Self);
end;

end.
