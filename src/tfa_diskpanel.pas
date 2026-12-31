{ tFolderAudit – thẻ Ổ đĩa › Sức khoẻ ổ đĩa (S.M.A.R.T.): danh sách ổ vật lý (trạng thái, tuổi thọ, nhiệt độ,
  giờ chạy, dữ liệu đã ghi, kết luận), chi tiết ổ đang chọn (kết luận bằng lời, phát hiện, xu hướng & dự báo – PRO) và bảng
  thuộc tính. Chỉ đọc. Lõi: tkit_smart (chung) + tfa_diskhealth (lịch sử, cảnh báo, báo cáo). }
unit tfa_diskpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms, Menus, Types,
  tfa_profiles, tfa_ui, tkit_smart;

type
  TDiskThread = class(TThread)
  protected
    procedure Execute; override;
  public
    A: TDiskHealthArray;
    Err: string;
  end;

  TDiskPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FA: TDiskHealthArray;
    FErr: string;
    FThread, FOld: TDiskThread;
    FDone: Boolean;
    Bar1, Side: TPanel;
    BtnRun, BtnTbw, BtnSched, BtnExport: TTfaButton;
    LblInfo, LblTitle, LblState: TLabel;
    LvDisks, LvAttrs: TListView;
    MmDetail: TMemo;
    PopExport: TPopupMenu;
    FOnSchedule: TNotifyEvent;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure RunClick(Sender: TObject);
    procedure TbwClick(Sender: TObject);
    procedure SchedClick(Sender: TObject);
    procedure ExportBtnClick(Sender: TObject);
    procedure ExportHtmlClick(Sender: TObject);
    procedure ExportCsvClick(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure DiskSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure DisksDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
      var DefaultDraw: Boolean);
    procedure DisksDrawItem(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure AttrsDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
      var DefaultDraw: Boolean);
    procedure ShowList;
    procedure ShowDisk(I: Integer);
    function CurIndex: Integer;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Activated;
    procedure StopAndWait;
    property OnSchedule: TNotifyEvent read FOnSchedule write FOnSchedule;
  end;

function AskSave(AOwner: TComponent; S: TAppSettings; const Title, Filter, Ext, Name: string; out FileName: string): Boolean;

implementation

uses
  Math, StrUtils, tfa_i18n, tfa_fmt, tfa_sys, tfa_pro, tfa_proform, tfa_diskhealth, tfa_services;

type
  { giữ lần đọc S.M.A.R.T. đang chạy + kết quả đang xem khi dựng lại cửa sổ chính (đổi ngôn ngữ / cỡ chữ) – tfa_services }
  TDiskPark = class(TSvcThreadPark)
    A: TDiskHealthArray;
    Err: string;
    WasDone: Boolean;
  end;

const
  PARK_DISKPANEL = 'diskpanel';  {noi18n}


procedure TDiskThread.Execute;
begin
  try
    A := ReadDiskHealth(Err, True);
  except
    on E: Exception do
      Err := E.Message;
  end;
end;

function StatusClr(S: TDiskStatus): TColor;
begin
  case S of
    dsGood: Result := ClrOk;
    dsCaution: Result := ClrWarn;
    dsBad: Result := ClrDanger;
  else
    Result := ClrMuted;
  end;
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

function NewMi(Menu: TPopupMenu; const Cap, AIcon: string; AClick: TNotifyEvent): TMenuItem;
begin
  Result := TMenuItem.Create(Menu);
  Result.Caption := Cap;
  Result.OnClick := AClick;
  if AIcon <> '' then
    Result.ImageIndex := AddIconToList(Menu.Images, AIcon, 'D');
  Menu.Items.Add(Result);
end;

{ ---------- panel ---------- }

constructor TDiskPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
begin
  inherited Create(AOwner);
  Parent := AParent;
  Align := alClient;
  BevelOuter := bvNone;
  Color := clWhite;
  FSettings := ASettings;
  DiskHealthInit;
  BuildUI;
  ShowList;
  TakeParked;
end;

{ dựng lại cửa sổ chính: nhận việc đang chạy / kết quả đang xem }
procedure TDiskPanel.TakeParked;
var
  pk: TDiskPark;
  done: Boolean;
begin
  pk := TDiskPark(SvcTake(PARK_DISKPANEL));
  if pk = nil then
    Exit;
  try
    FA := pk.A;
    FErr := pk.Err;
    FDone := pk.WasDone;
    FThread := TDiskThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  ShowList;
  if FThread <> nil then
  begin
    BtnRun.Enabled := False;
    LblInfo.Caption := _('Đang đọc S.M.A.R.T.…');
    if done then
      ThreadDone(FThread);
  end;
end;

destructor TDiskPanel.Destroy;
var
  pk: TDiskPark;
begin
  if SvcRebuilding then
  begin
    pk := TDiskPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    pk.A := FA;
    pk.Err := FErr;
    pk.WasDone := FDone;
    SvcPark(PARK_DISKPANEL, pk);
  end;
  StopAndWait;
  FOld.Free;
  inherited Destroy;
end;

procedure TDiskPanel.StopAndWait;
begin
  if FThread <> nil then
  begin
    FThread.OnTerminate := nil;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

procedure TDiskPanel.BuildUI;
var
  sp: TSplitter;
  bot: TPanel;
begin
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(44);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar;
  BtnRun := MkBtn(Bar1, bkPrimary, _('Đọc lại'), 'refresh-cw', @RunClick);
  BtnRun.Hint := _('Đọc S.M.A.R.T. của mọi ổ cứng trên máy (chỉ đọc – Windows cần Quyền quản trị)');
  BtnTbw := MkBtn(Bar1, bkLight, _('Mức ghi bảo hành…'), 'pencil', @TbwClick);
  BtnTbw.Hint := _('Nhập mức ghi bảo hành (TBW) của ổ đang chọn – dùng để tính % đã ghi và dự báo');
  BtnSched := MkBtn(Bar1, bkLight, _('Theo dõi theo lịch…'), 'calendar-clock', @SchedClick);
  BtnSched.Hint := _('Đặt lịch đọc mỗi ngày: ghi lịch sử, báo email khi ổ cần chú ý / lỗi mới phát sinh (PRO)');
  BtnExport := MkBtn(Bar1, bkLight, _('Xuất báo cáo'), 'file-down', @ExportBtnClick);
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := Bar1;
  LblInfo.ShowAccelChar := False;
  LblInfo.AutoSize := False;
  LblInfo.Layout := tlCenter;
  LblInfo.WordWrap := True;
  LblInfo.Font.Color := ClrText;
  PopExport := TPopupMenu.Create(Self);
  PopExport.Images := MakeImageList(Self, S(16));
  NewMi(PopExport, _('Báo cáo HTML (in / lưu PDF từ trình duyệt)…'), 'file-text', @ExportHtmlClick);
  NewMi(PopExport, _('Danh sách CSV (Excel)…'), 'sheet', @ExportCsvClick);

  LvDisks := MkLv(Self, Self);
  LvDisks.Top := Bar1.Height + 1;
  LvDisks.Align := alTop;
  LvDisks.Height := S(170);
  AddCol(LvDisks, _('Sức khoẻ'), S(110));
  AddCol(LvDisks, _('Ổ'), S(80));
  AddCol(LvDisks, _('Model'), S(250));
  AddCol(LvDisks, _('Loại'), S(110));
  AddCol(LvDisks, _('Dung lượng'), S(84), True);
  AddCol(LvDisks, _('Tuổi thọ'), S(74), True);
  AddCol(LvDisks, _('Nhiệt độ'), S(74), True);
  AddCol(LvDisks, _('Đã chạy'), S(150), True);
  AddCol(LvDisks, _('Đã ghi'), S(130), True);
  AddCol(LvDisks, _('Kết luận'), S(520));
  LvDisks.OnSelectItem := @DiskSelect;
  LvDisks.OnCustomDrawSubItem := @DisksDraw;
  LvDisks.OnCustomDrawItem := @DisksDrawItem;
  sp := TSplitter.Create(Self);
  sp.Parent := Self;
  sp.Align := alTop;
  sp.Top := LvDisks.Top + LvDisks.Height + 1;
  sp.Height := S(5);
  bot := TPanel.Create(Self);
  bot.Parent := Self;
  bot.Align := alClient;
  bot.BevelOuter := bvNone;
  bot.Color := clWhite;
  Side := TPanel.Create(Self);
  Side.Parent := bot;
  Side.Align := alLeft;
  Side.Width := S(520);
  Side.BevelOuter := bvNone;
  Side.Color := clWhite;
  LblTitle := TLabel.Create(Self);
  LblTitle.Parent := Side;
  LblTitle.Align := alTop;
  LblTitle.ShowAccelChar := False;
  LblTitle.BorderSpacing.Left := S(10);
  LblTitle.BorderSpacing.Top := S(8);
  LblTitle.Font.Name := UIFontHead;
  LblTitle.Font.Style := [fsBold];
  LblTitle.Font.Size := FS(11);
  LblTitle.Font.Color := ClrInk;
  LblState := TLabel.Create(Self);
  LblState.Parent := Side;
  LblState.Align := alTop;
  LblState.Top := S(40);
  LblState.ShowAccelChar := False;
  LblState.BorderSpacing.Left := S(10);
  LblState.BorderSpacing.Top := S(2);
  LblState.BorderSpacing.Bottom := S(4);
  LblState.Font.Name := UIFontHead;
  LblState.Font.Style := [fsBold];
  LblState.Font.Size := FS(13);
  MmDetail := TMemo.Create(Self);
  MmDetail.Parent := Side;
  MmDetail.Align := alClient;
  MmDetail.ReadOnly := True;
  MmDetail.BorderStyle := bsNone;
  MmDetail.ScrollBars := ssAutoVertical;
  MmDetail.WordWrap := True;
  MmDetail.BorderSpacing.Left := S(10);
  MmDetail.BorderSpacing.Right := S(6);
  MmDetail.Color := clWhite;
  MmDetail.Font.Color := ClrText;
  sp := TSplitter.Create(Self);
  sp.Parent := bot;
  sp.Align := alLeft;
  sp.Left := Side.Width + 1;
  sp.Width := S(5);
  LvAttrs := MkLv(Self, bot);
  LvAttrs.Align := alClient;
  AddCol(LvAttrs, 'ID', S(40));
  AddCol(LvAttrs, _('Thuộc tính'), S(230));
  AddCol(LvAttrs, _('Hiện tại'), S(66), True);
  AddCol(LvAttrs, _('Tệ nhất'), S(66), True);
  AddCol(LvAttrs, _('Ngưỡng'), S(66), True);
  AddCol(LvAttrs, 'Raw', S(110), True);
  AddCol(LvAttrs, _('Giá trị'), S(150), True);
  AddCol(LvAttrs, _('Ý nghĩa'), S(560));
  LvAttrs.OnCustomDrawSubItem := @AttrsDraw;
end;

procedure TDiskPanel.LayoutBar(Sender: TObject);
var
  y, x: Integer;
begin
  if not Bar1.HandleAllocated then
    Exit;
  y := (Bar1.Height - S(30)) div 2;
  BtnRun.SetBounds(S(10), y, BtnRun.Width, S(30));
  BtnTbw.SetBounds(BtnRun.Left + BtnRun.Width + S(8), y, BtnTbw.Width, S(30));
  BtnSched.SetBounds(BtnTbw.Left + BtnTbw.Width + S(8), y, BtnSched.Width, S(30));
  BtnExport.SetBounds(Bar1.Width - S(10) - BtnExport.Width, y, BtnExport.Width, S(30));
  x := BtnSched.Left + BtnSched.Width + S(12);
  LblInfo.SetBounds(x, 0, Max(S(50), BtnExport.Left - x - S(10)), Bar1.Height);
end;

procedure TDiskPanel.Activated;
begin
  if not FDone and (FThread = nil) then
    RunClick(nil);
end;

procedure TDiskPanel.RunClick(Sender: TObject);
begin
  if FThread <> nil then
    Exit;
  FDone := True;
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  FThread := TDiskThread.Create(True);
  FThread.FreeOnTerminate := False;
  FThread.OnTerminate := @ThreadDone;
  BtnRun.Enabled := False;
  LblInfo.Font.Color := ClrText;
  LblInfo.Caption := _('Đang đọc S.M.A.R.T.…');
  FThread.Start;
end;

procedure TDiskPanel.ThreadDone(Sender: TObject);
begin
  FA := FThread.A;
  FErr := FThread.Err;
  FOld := FThread;     // không giải phóng luồng trong OnTerminate của chính nó
  FThread := nil;
  BtnRun.Enabled := True;
  ShowList;
end;

function TDiskPanel.CurIndex: Integer;
begin
  if (LvDisks.Selected <> nil) and (LvDisks.Selected.Index <= High(FA)) then
    Result := LvDisks.Selected.Index
  else
    Result := -1;
end;

procedure TDiskPanel.ShowList;
var
  i, keep, nProb: Integer;
  it: TListItem;
  d: TDiskHealth;
begin
  keep := Max(CurIndex, 0);
  LvDisks.Items.BeginUpdate;
  try
    LvDisks.Items.Clear;
    for i := 0 to High(FA) do
    begin
      d := FA[i];
      it := LvDisks.Items.Add;
      case d.Status of
        dsGood: it.Caption := '✔ ' + SmartStatusName(d.Status);
        dsCaution: it.Caption := '⚠ ' + SmartStatusName(d.Status);
        dsBad: it.Caption := '✖ ' + SmartStatusName(d.Status);
      else
        it.Caption := '? ' + SmartStatusName(d.Status);
      end;
      it.SubItems.Add(d.Letters);
      it.SubItems.Add(d.Model);
      it.SubItems.Add(SmartKindName(d));
      it.SubItems.Add(IfThen(d.Size > 0, SmartFmtBytes(d.Size), ''));
      it.SubItems.Add(IfThen(d.LifePct >= 0, IntToStr(d.LifePct) + '%', ''));
      it.SubItems.Add(IfThen(d.TempC >= 0, IntToStr(d.TempC) + ' °C', ''));
      it.SubItems.Add(IfThen(d.PowerOnHours >= 0, SmartFmtHours(d.PowerOnHours), ''));
      it.SubItems.Add(IfThen(d.HostWrites >= 0, SmartFmtBytes(d.HostWrites) + IfThen(d.Tbw > 0,
        ' / ' + FormatFloat('0', d.Tbw) + ' TBW'), ''));
      it.SubItems.Add(d.Verdict);
    end;
  finally
    LvDisks.Items.EndUpdate;
  end;
  nProb := DiskProblemCount(FA);
  if FErr <> '' then
  begin
    LblInfo.Font.Color := ClrWarn;
    LblInfo.Caption := FErr;
  end
  else if not FDone then
    LblInfo.Caption := ''
  else if Length(FA) = 0 then
    LblInfo.Caption := _('Không tìm thấy ổ đĩa vật lý nào.')
  else if nProb > 0 then
  begin
    LblInfo.Font.Color := ClrDanger;
    LblInfo.Caption := Format(_('%d / %d ổ cần chú ý – xem chi tiết bên dưới.'), [nProb, Length(FA)]);
  end
  else
  begin
    LblInfo.Font.Color := ClrOk;
    LblInfo.Caption := Format(_('%d ổ – không có ổ nào báo lỗi.'), [Length(FA)]);
  end;
  BtnExport.Enabled := Length(FA) > 0;
  BtnTbw.Enabled := Length(FA) > 0;
  if Length(FA) > 0 then
  begin
    LvDisks.Selected := LvDisks.Items[Min(keep, High(FA))];
    ShowDisk(LvDisks.Selected.Index);
  end
  else
    ShowDisk(-1);
end;

procedure TDiskPanel.ShowDisk(I: Integer);
var
  d: TDiskHealth;
  j: Integer;
  l: TStringList;
  t: TDiskTrend;
  lines: TStringArray;
  it: TListItem;
  s: string;
begin
  LvAttrs.Items.BeginUpdate;
  l := TStringList.Create;
  try
    LvAttrs.Items.Clear;
    if (I < 0) or (I > High(FA)) then
    begin
      LblTitle.Caption := _('Sức khoẻ ổ đĩa (S.M.A.R.T.)');
      LblState.Caption := '';
      if FDone then
        MmDetail.Text := ''
      else
        MmDetail.Text := _('Bấm Đọc lại để đọc S.M.A.R.T. của mọi ổ cứng.');
      Exit;
    end;
    d := FA[I];
    LblTitle.Caption := d.Model + IfThen(d.Letters <> '', '  (' + d.Letters + ')');
    s := SmartStatusName(d.Status);
    if d.LifePct >= 0 then
      s := s + ' · ' + Format(_('tuổi thọ %d%%'), [d.LifePct]);
    if d.TempC >= 0 then
      s := s + ' · ' + IntToStr(d.TempC) + ' °C';
    LblState.Caption := s;
    LblState.Font.Color := StatusClr(d.Status);
    l.Add(d.Verdict);
    l.Add('');
    for j := 0 to High(d.Findings) do
      l.Add(IfThen(d.Findings[j].Level in [dsCaution, dsBad], '⚠ ', '• ') + d.Findings[j].Text);
    if d.SmartOk then
    begin
      l.Add('');
      if ProAllowed(pfDiskHealth) then
      begin
        t := DiskTrendOf(d, Now);
        lines := DiskTrendLines(d, t);
        for j := 0 to High(lines) do
          l.Add('↗ ' + lines[j]);
      end
      else
        l.Add(_('↗ Xu hướng, dự báo ngày chạm mức bảo hành, lỗi mới phát sinh, cảnh báo email: tính năng PRO.'));
    end;
    l.Add('');
    l.Add(SmartKindName(d) + ' · ' + SmartFmtBytes(d.Size) + ' · ' + d.Device);
    if d.Serial <> '' then
      l.Add('Serial: ' + d.Serial + IfThen(d.Firmware <> '', ' · Firmware: ' + d.Firmware));
    if d.HostReads >= 0 then
      l.Add(_('Đã đọc: ') + SmartFmtBytes(d.HostReads));
    if d.PowerCycles >= 0 then
      l.Add(_('Số lần bật nguồn: ') + FmtInt(d.PowerCycles));
    if d.Tbw > 0 then
      l.Add(Format(_('Mức ghi bảo hành: %s TBW (%s)'), [FormatFloat('0', d.Tbw),
        IfThen(d.TbwUser, _('bạn nhập'), _('theo thông số hãng – tham khảo'))]));
    if (d.Err <> '') and d.SmartOk then
      l.Add(d.Err);
    MmDetail.Text := l.Text;
    MmDetail.SelStart := 0;
    for j := 0 to High(d.Attrs) do
    begin
      it := LvAttrs.Items.Add;
      if d.Attrs[j].Id > 0 then
      begin
        it.Caption := IntToHex(d.Attrs[j].Id, 2);
        it.SubItems.Add(d.Attrs[j].Name);
        it.SubItems.Add(IntToStr(d.Attrs[j].Cur));
        it.SubItems.Add(IntToStr(d.Attrs[j].Worst));
        it.SubItems.Add(IfThen(d.Attrs[j].Thresh >= 0, IntToStr(d.Attrs[j].Thresh), '–'));
        it.SubItems.Add(IntToHex(d.Attrs[j].Raw, 12));
        it.SubItems.Add(d.Attrs[j].Value);
        it.SubItems.Add(SmartAttrHelp(d.Attrs[j].Id, d.Vendor));
      end
      else
      begin
        it.Caption := '';
        it.SubItems.Add(d.Attrs[j].Name);
        it.SubItems.Add('');
        it.SubItems.Add('');
        it.SubItems.Add('');
        it.SubItems.Add(IntToStr(d.Attrs[j].Raw));
        it.SubItems.Add(d.Attrs[j].Value);
        it.SubItems.Add('');
      end;
    end;
  finally
    l.Free;
    LvAttrs.Items.EndUpdate;
  end;
end;

procedure TDiskPanel.DiskSelect(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if Selected and (Item <> nil) then
    ShowDisk(Item.Index);
end;

procedure TDiskPanel.DisksDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
  var DefaultDraw: Boolean);
begin
  DefaultDraw := True;
  if (Item = nil) or (Item.Index > High(FA)) then
    Exit;
  if SubItem in [0, 9] then
  begin
    Sender.Canvas.Font.Color := StatusClr(FA[Item.Index].Status);
    if SubItem = 0 then
      Sender.Canvas.Font.Style := [fsBold];
  end
  else
  begin
    Sender.Canvas.Font.Color := ClrText;
    Sender.Canvas.Font.Style := [];
  end;
end;

procedure TDiskPanel.DisksDrawItem(Sender: TCustomListView; Item: TListItem; State: TCustomDrawState;
  var DefaultDraw: Boolean);
begin
  DefaultDraw := True;
  if (Item = nil) or (Item.Index > High(FA)) then
    Exit;
  Sender.Canvas.Font.Color := StatusClr(FA[Item.Index].Status);
  Sender.Canvas.Font.Style := [fsBold];
end;

procedure TDiskPanel.AttrsDraw(Sender: TCustomListView; Item: TListItem; SubItem: Integer; State: TCustomDrawState;
  var DefaultDraw: Boolean);
var
  i: Integer;
begin
  DefaultDraw := True;
  i := CurIndex;
  Sender.Canvas.Font.Color := ClrText;
  if (i < 0) or (Item = nil) or (Item.Index > High(FA[i].Attrs)) then
    Exit;
  if FA[i].Attrs[Item.Index].Failing then
    Sender.Canvas.Font.Color := ClrDanger
  else if SubItem = 7 then
    Sender.Canvas.Font.Color := ClrMuted;
end;

procedure TDiskPanel.TbwClick(Sender: TObject);
var
  i: Integer;
  v: string;
  tb: Double;
begin
  i := CurIndex;
  if i < 0 then
    Exit;
  if FA[i].TbwUser then
    v := FormatFloat('0.##', FA[i].Tbw)
  else
    v := '';
  if not InputQuery(FA[i].Model, Format(_('Mức ghi bảo hành (TBW, đơn vị TB) của ổ này – xem trên trang của hãng.%sĐể trống = dùng bảng của tFolderAudit%s.'),
    [LineEnding, IfThen(SmartTbwLookup(FA[i].Model, FA[i].Size) > 0, ' (' + FormatFloat('0', SmartTbwLookup(FA[i].Model, FA[i].Size)) + ' TBW)',
    ' ' + _('(chưa có model này)'))]), v) then
    Exit;
  v := StringReplace(Trim(v), ',', '.', []);
  tb := StrToFloatDef(v, 0, DefaultFormatSettings);
  if (tb = 0) and (Pos('.', v) > 0) then
    tb := StrToFloatDef(StringReplace(v, '.', DefaultFormatSettings.DecimalSeparator, []), 0);
  SetDiskTbwUser(FA[i], tb);
  FA[i].TbwUser := tb > 0;
  if tb > 0 then
    FA[i].Tbw := tb
  else
    FA[i].Tbw := 0;
  SmartEvaluate(FA[i]);
  ShowList;
end;

procedure TDiskPanel.SchedClick(Sender: TObject);
begin
  if not ProAllowed(pfDiskHealth) then
  begin
    ProLockedDlg(pfDiskHealth);
    Exit;
  end;
  if Assigned(FOnSchedule) then
    FOnSchedule(Self);
end;

procedure TDiskPanel.ExportBtnClick(Sender: TObject);
var
  p: TPoint;
begin
  if not ProAllowed(pfDiskHealth) then
  begin
    ProLockedDlg(pfDiskHealth);
    Exit;
  end;
  p := BtnExport.ClientToScreen(Point(0, BtnExport.Height));
  PopExport.PopUp(p.X, p.Y);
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

procedure TDiskPanel.ExportHtmlClick(Sender: TObject);
var
  fn: string;
begin
  if not AskSave(Self, FSettings, _('Xuất báo cáo sức khoẻ ổ đĩa'), _('Trang HTML|*.html'), 'html',
    _('SucKhoeOCung') + '_' + MachineName + '_' + FormatDateTime('yyyymmdd-hhnn', Now), fn) then
    Exit;
  WriteDiskHealthHtml(FA, FErr, True, fn);
  if FSettings.OpenAfter then
    ShellOpen(fn);
end;

procedure TDiskPanel.ExportCsvClick(Sender: TObject);
var
  fn: string;
begin
  if not AskSave(Self, FSettings, _('Xuất sức khoẻ ổ đĩa'), _('CSV (Excel)|*.csv'), 'csv',
    _('SucKhoeOCung') + '_' + MachineName + '_' + FormatDateTime('yyyymmdd-hhnn', Now), fn) then
    Exit;
  WriteDiskHealthCsv(FA, fn);
  if FSettings.OpenAfter then
    ShellOpen(fn);
end;

end.
