{ tFolderAudit – thẻ Tìm file › Tìm nhanh: tìm theo tên trên cả ổ, gõ tới đâu ra tới đó (kiểu Everything).
  Windows NTFS + Quyền quản trị: chỉ mục từ MFT / nhật ký USN (vài giây, tự cập nhật theo nhật ký); khác: duyệt thư mục.
  Danh sách ảo (OwnerData) – hàng triệu mục vẫn nhẹ. Menu chuột phải: mở, mở thư mục chứa, sao chép đường dẫn, quét dung lượng. Miễn phí.
  Lõi: tfa_quickfind. }
unit tfa_quickpanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, Dialogs, Forms, Menus,
  tfa_profiles, tfa_ui, tfa_quickfind;

type
  TQfScanEvent = procedure(const Path: string) of object;

  TQfThread = class(TThread)
  protected
    procedure Execute; override;
  public
    Roots: TStringArray;
    Idx: array of TQuickIndex;
    CurIdx: Integer;   // ổ đang lập chỉ mục (số nguyên – đọc từ luồng giao diện an toàn)
  end;

  TQuickPanel = class(TPanel)
  private
    FSettings: TAppSettings;
    FIdx: array of TQuickIndex;
    FHits: TQfHitArray;
    FTotal: Integer;
    FThread, FOld: TQfThread;
    FLastRefresh: QWord;
    FOnScan: TQfScanEvent;
    Bar1: TPanel;
    EdQ: TEdit;
    CbScope: TComboBox;
    BtnIndex, BtnHelp: TTfaButton;
    LblInfo: TLabel;
    Lv: TListView;
    Tmr, TmrBusy: TTimer;
    Pm: TPopupMenu;
    procedure BuildUI;
    procedure LayoutBar(Sender: TObject);
    procedure QChange(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure BusyTick(Sender: TObject);
    procedure IndexClick(Sender: TObject);
    procedure HelpClick(Sender: TObject);
    procedure ScopeChange(Sender: TObject);
    procedure ThreadDone(Sender: TObject);
    procedure TakeParked;
    procedure LvData(Sender: TObject; Item: TListItem);
    procedure LvDbl(Sender: TObject);
    procedure QKey(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure MiOpen(Sender: TObject);
    procedure MiReveal(Sender: TObject);
    procedure MiCopy(Sender: TObject);
    procedure MiScan(Sender: TObject);
    procedure StartIndex;
    procedure FreeIdx;
    procedure DoSearch;
    function SelPath: string;
    function IdxInfo: string;
  public
    constructor CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
    destructor Destroy; override;
    procedure Activated;
    procedure StopAndWait;
    procedure FocusSearch;
    procedure SetQuery(const Q: string);
    property OnScan: TQfScanEvent read FOnScan write FOnScan;
  end;

implementation

uses
  Math, StrUtils, Clipbrd, LCLType, tfa_i18n, tfa_fmt, tfa_sys, tfa_brand, tfa_services;

type
  { giữ lần lập chỉ mục đang chạy + chỉ mục đã có (tìm tiếp không cần lập lại) khi dựng lại cửa sổ chính (đổi ngôn ngữ / cỡ chữ) – tfa_services }
  TQuickPark = class(TSvcThreadPark)
    Idx: array of TQuickIndex;
    Hits: TQfHitArray;
    Total: Integer;
    destructor Destroy; override;
  end;

const
  PARK_QUICKPANEL = 'quickpanel';  {noi18n}

destructor TQuickPark.Destroy;
var
  i: Integer;
begin
  inherited Destroy;   // chờ lần lập chỉ mục (nếu có) xong – luồng tự giải phóng chỉ mục của nó
  for i := 0 to High(Idx) do
    Idx[i].Free;
end;


procedure TQfThread.Execute;
var
  i: Integer;
begin
  SetLength(Idx, Length(Roots));
  for i := 0 to High(Roots) do
  begin
    if Terminated then
      Break;
    CurIdx := i;
    Idx[i] := TQuickIndex.Create(Roots[i]);
    try
      Idx[i].Build;
    except
      on E: Exception do
        Idx[i].Note := E.Message;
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

constructor TQuickPanel.CreatePanel(AOwner: TComponent; AParent: TWinControl; ASettings: TAppSettings);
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

{ dựng lại cửa sổ chính: nhận việc đang chạy / kết quả đang xem }
procedure TQuickPanel.TakeParked;
var
  pk: TQuickPark;
  done: Boolean;
begin
  pk := TQuickPark(SvcTake(PARK_QUICKPANEL));
  if pk = nil then
    Exit;
  try
    FIdx := pk.Idx;
    FHits := pk.Hits;
    FTotal := pk.Total;
    FThread := TQfThread(pk.Release(@ThreadDone, done));
  finally
    pk.Free;
  end;
  LblInfo.Caption := IdxInfo;
  if Trim(EdQ.Text) <> '' then
    DoSearch;
  if FThread <> nil then
  begin
    BtnIndex.Enabled := False;
    LblInfo.Caption := _('Đang lập chỉ mục…');
    TmrBusy.Enabled := True;
    if done then
      ThreadDone(FThread);
  end;
end;

destructor TQuickPanel.Destroy;
var
  pk: TQuickPark;
begin
  if SvcRebuilding then
  begin
    pk := TQuickPark.Create;
    pk.Hold(FThread);
    FThread := nil;
    pk.Idx := FIdx;
    pk.Hits := FHits;
    pk.Total := FTotal;
    FIdx := nil;
    SvcPark(PARK_QUICKPANEL, pk);
  end;
  StopAndWait;
  FOld.Free;
  FreeIdx;
  inherited Destroy;
end;

procedure TQuickPanel.FreeIdx;
var
  x: TQuickIndex;
begin
  for x in FIdx do
    x.Free;
  FIdx := nil;
end;

procedure TQuickPanel.StopAndWait;
var
  x: TQuickIndex;
begin
  if FThread <> nil then
  begin
    FThread.OnTerminate := nil;
    FThread.Terminate;
    for x in FThread.Idx do
      if x <> nil then
        x.Cancel := True;
    FThread.WaitFor;
    for x in FThread.Idx do
      x.Free;
    FreeAndNil(FThread);
  end;
end;

procedure TQuickPanel.BuildUI;
var
  d: string;
  function Mi(const Cap: string; Ev: TNotifyEvent): TMenuItem;
  begin
    Result := TMenuItem.Create(Pm);
    Result.Caption := Cap;
    Result.OnClick := Ev;
    Pm.Items.Add(Result);
  end;
begin
  Bar1 := TPanel.Create(Self);
  Bar1.Parent := Self;
  Bar1.Align := alTop;
  Bar1.Height := S(48);
  Bar1.BevelOuter := bvNone;
  Bar1.Color := clWhite;
  Bar1.OnResize := @LayoutBar;
  EdQ := TEdit.Create(Self);
  EdQ.Parent := Bar1;
  EdQ.Font.Height := -S(16);
  EdQ.TextHint := _('Gõ tên file / thư mục…   VD: hop dong ext:pdf · *.bak size:>1gb · path:KeToan folder:');
  EdQ.OnChange := @QChange;
  EdQ.OnKeyDown := @QKey;
  CbScope := TComboBox.Create(Self);
  CbScope.Parent := Bar1;
  CbScope.Style := csDropDownList;
  {$IFDEF WINDOWS}
  CbScope.Items.Add(_('Mọi ổ cứng'));
  {$ENDIF}
  for d in QfDrives do
    CbScope.Items.Add(d);
  {$IFNDEF WINDOWS}
  CbScope.Items.Add(GetUserDir);
  {$ENDIF}
  CbScope.ItemIndex := Min(CbScope.Items.Count - 1, Max(0, FSettings.VInt('quick.scope', 0)));
  CbScope.OnChange := @ScopeChange;
  BtnIndex := MkBtn(Bar1, bkLight, _('Lập lại chỉ mục'), 'refresh-cw', @IndexClick);
  BtnIndex.Hint := _('Đọc lại danh sách tên file của ổ (NTFS + Quyền quản trị: đọc MFT – vài giây; khác: duyệt thư mục)');
  BtnHelp := MkBtn(Bar1, bkLight, '', 'circle-help', @HelpClick);
  BtnHelp.Hint := _('Cú pháp tìm');
  BtnHelp.Width := S(34);

  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := Self;
  LblInfo.Align := alTop;
  LblInfo.Top := S(50);
  LblInfo.ShowAccelChar := False;
  LblInfo.BorderSpacing.Left := S(12);
  LblInfo.BorderSpacing.Bottom := S(4);
  LblInfo.Font.Color := ClrMuted;

  Pm := TPopupMenu.Create(Self);
  Mi(_('Mở'), @MiOpen);
  Mi(_('Mở thư mục chứa'), @MiReveal);
  Mi(_('Sao chép đường dẫn'), @MiCopy);
  Mi(_('Quét dung lượng thư mục này'), @MiScan);

  Lv := TListView.Create(Self);
  Lv.Parent := Self;
  Lv.Align := alClient;
  Lv.ViewStyle := vsReport;
  Lv.ReadOnly := True;
  Lv.RowSelect := True;
  Lv.BorderStyle := bsNone;
  Lv.OwnerData := True;
  Lv.OnData := @LvData;
  Lv.OnDblClick := @LvDbl;
  Lv.PopupMenu := Pm;
  with Lv.Columns.Add do begin Caption := _('Tên'); Width := S(320); end;
  with Lv.Columns.Add do begin Caption := _('Thư mục'); Width := S(520); end;
  with Lv.Columns.Add do begin Caption := _('Dung lượng'); Width := S(110); Alignment := taRightJustify; end;
  with Lv.Columns.Add do begin Caption := _('Sửa lúc'); Width := S(140); end;

  Tmr := TTimer.Create(Self);
  Tmr.Enabled := False;
  Tmr.Interval := 220;
  Tmr.OnTimer := @TimerTick;
  TmrBusy := TTimer.Create(Self);
  TmrBusy.Enabled := False;
  TmrBusy.Interval := 500;
  TmrBusy.OnTimer := @BusyTick;
  LblInfo.Caption := _('Bấm vào ô tìm để lập chỉ mục ổ đĩa (lần đầu), rồi gõ tên cần tìm.');
end;

procedure TQuickPanel.LayoutBar(Sender: TObject);
var
  y: Integer;
begin
  if not Bar1.HandleAllocated then
    Exit;
  y := (Bar1.Height - S(32)) div 2;
  BtnHelp.SetBounds(Bar1.Width - S(10) - BtnHelp.Width, y, BtnHelp.Width, S(32));
  BtnIndex.SetBounds(BtnHelp.Left - S(8) - BtnIndex.Width, y, BtnIndex.Width, S(32));
  CbScope.SetBounds(BtnIndex.Left - S(8) - S(150), y + S(2), S(150), S(28));
  EdQ.SetBounds(S(10), y, Max(S(200), CbScope.Left - S(18)), S(32));
end;

procedure TQuickPanel.Activated;
begin
  if (Length(FIdx) = 0) and (FThread = nil) then
    StartIndex;
  FocusSearch;
end;

procedure TQuickPanel.FocusSearch;
begin
  if EdQ.CanFocus then
  try
    EdQ.SetFocus;
    EdQ.SelectAll;
  except
  end;
end;

procedure TQuickPanel.SetQuery(const Q: string);
begin
  EdQ.Text := Q;
  if FThread = nil then
    DoSearch;
end;

procedure TQuickPanel.ScopeChange(Sender: TObject);
begin
  FSettings.SetV('quick.scope', IntToStr(CbScope.ItemIndex));
  StartIndex;
end;

procedure TQuickPanel.IndexClick(Sender: TObject);
begin
  StartIndex;
end;

procedure TQuickPanel.StartIndex;
var
  t: TQfThread;
begin
  StopAndWait;
  if FOld <> nil then
  begin
    FOld.WaitFor;
    FreeAndNil(FOld);
  end;
  FreeIdx;
  FHits := nil;
  Lv.Items.Count := 0;
  t := TQfThread.Create(True);
  t.FreeOnTerminate := False;
  {$IFDEF WINDOWS}
  if CbScope.ItemIndex <= 0 then
    t.Roots := QfDrives
  else
  {$ENDIF}
  begin
    SetLength(t.Roots, 1);
    t.Roots[0] := CbScope.Text;
  end;
  t.OnTerminate := @ThreadDone;
  FThread := t;
  BtnIndex.Enabled := False;
  LblInfo.Caption := _('Đang lập chỉ mục…');
  TmrBusy.Enabled := True;
  t.Start;
end;

procedure TQuickPanel.BusyTick(Sender: TObject);
var
  i, n: Integer;
begin
  if FThread = nil then
  begin
    TmrBusy.Enabled := False;
    Exit;
  end;
  n := 0;
  for i := 0 to High(FThread.Idx) do
    if FThread.Idx[i] <> nil then
      Inc(n, FThread.Idx[i].Count);
  LblInfo.Caption := Format(_('Đang lập chỉ mục %s… %s mục'), [FThread.Roots[Max(0, Min(High(FThread.Roots), FThread.CurIdx))], FmtInt(n)]);
end;

function TQuickPanel.IdxInfo: string;
var
  x: TQuickIndex;
  n: Integer;
  src, notes: string;
  sec: Double;
begin
  n := 0;
  sec := 0;
  src := '';
  notes := '';
  for x in FIdx do
  begin
    Inc(n, x.Count);
    sec := sec + x.Seconds;
    if Pos(x.Source, src) = 0 then
      src := src + IfThen(src <> '', ' + ', '') + x.Source;
    if (x.Note <> '') and (notes = '') then
      notes := x.Note;
  end;
  src := StringReplace(StringReplace(src, 'usn', _('MFT / USN'), []), 'walk', _('duyệt thư mục'), []);
  Result := Format(_('Chỉ mục: %s mục (%s, %s)'), [FmtInt(n), src, FmtDuration(Round(sec * 1000))]) + IfThen(notes <> '', ' · ' + notes, '');
end;

procedure TQuickPanel.ThreadDone(Sender: TObject);
begin
  FIdx := FThread.Idx;
  FThread.Idx := nil;
  FOld := FThread;
  FThread := nil;
  TmrBusy.Enabled := False;
  BtnIndex.Enabled := True;
  FLastRefresh := GetTickCount64;
  LblInfo.Caption := IdxInfo;
  if Trim(EdQ.Text) <> '' then
    DoSearch;
end;

procedure TQuickPanel.QChange(Sender: TObject);
begin
  Tmr.Enabled := False;
  Tmr.Enabled := True;
end;

procedure TQuickPanel.TimerTick(Sender: TObject);
begin
  Tmr.Enabled := False;
  if FThread = nil then
    DoSearch;
end;

procedure TQuickPanel.DoSearch;
var
  x: TQuickIndex;
  t0: QWord;
  q: string;
begin
  q := Trim(EdQ.Text);
  if q = '' then
  begin
    FHits := nil;
    FTotal := 0;
    Lv.Items.Count := 0;
    Lv.Invalidate;
    LblInfo.Caption := IdxInfo;
    Exit;
  end;
  // chỉ mục MFT tự cập nhật theo nhật ký USN (rẻ)
  if GetTickCount64 - FLastRefresh > 3000 then
  begin
    for x in FIdx do
      if (x.Source = 'usn') and (x.Refresh < 0) then
        x.Build;   // nhật ký USN đã quay vòng / bị xoá → đọc lại
    FLastRefresh := GetTickCount64;
  end;
  t0 := GetTickCount64;
  Screen.Cursor := crHourGlass;
  try
    FHits := QfSearch(FIdx, q, 5000, '', FTotal);
  finally
    Screen.Cursor := crDefault;
  end;
  Lv.Items.Count := Length(FHits);
  Lv.Invalidate;
  if Length(FHits) > 0 then
    Lv.Items[0].MakeVisible(False);
  if FTotal > Length(FHits) then
    LblInfo.Caption := Format(_('%s kết quả (hiện %s đầu) · %s ms · %s'), [FmtInt(FTotal), FmtInt(Length(FHits)),
      FmtInt(GetTickCount64 - t0), IdxInfo])
  else
    LblInfo.Caption := Format(_('%s kết quả · %s ms · %s'), [FmtInt(FTotal), FmtInt(GetTickCount64 - t0), IdxInfo]);
end;

procedure TQuickPanel.LvData(Sender: TObject; Item: TListItem);
var
  h: TQfHit;
begin
  if (Item.Index < 0) or (Item.Index > High(FHits)) then
    Exit;
  h := FHits[Item.Index];
  Item.Caption := ExtractFileName(h.Path) + IfThen(h.IsDir, PathDelim, '');
  Item.SubItems.Add(ExtractFileDir(h.Path));
  if h.IsDir or (h.Size < 0) then
    Item.SubItems.Add('')
  else
    Item.SubItems.Add(FmtSize(h.Size));
  if h.Modified > 0 then
    Item.SubItems.Add(FmtDate(h.Modified))
  else
    Item.SubItems.Add('');
end;

function TQuickPanel.SelPath: string;
begin
  if (Lv.ItemIndex >= 0) and (Lv.ItemIndex <= High(FHits)) then
    Result := FHits[Lv.ItemIndex].Path
  else
    Result := '';
end;

procedure TQuickPanel.LvDbl(Sender: TObject);
begin
  MiOpen(nil);
end;

procedure TQuickPanel.QKey(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_DOWN) and (Length(FHits) > 0) then
  begin
    Lv.SetFocus;
    Lv.ItemIndex := 0;
    Key := 0;
  end
  else if Key = VK_RETURN then
  begin
    Tmr.Enabled := False;
    if FThread = nil then
      DoSearch;
    Key := 0;
  end;
end;

procedure TQuickPanel.MiOpen(Sender: TObject);
begin
  if SelPath <> '' then
    ShellOpen(SelPath);
end;

procedure TQuickPanel.MiReveal(Sender: TObject);
begin
  if SelPath <> '' then
    RevealInExplorer(SelPath);
end;

procedure TQuickPanel.MiCopy(Sender: TObject);
var
  i: Integer;
  s: string;
begin
  s := '';
  for i := 0 to Lv.Items.Count - 1 do
    if Lv.Items[i].Selected and (i <= High(FHits)) then
      s := s + FHits[i].Path + LineEnding;
  if s = '' then
    s := SelPath;
  if s <> '' then
    Clipboard.AsText := TrimRight(s);
end;

procedure TQuickPanel.MiScan(Sender: TObject);
var
  p: string;
begin
  p := SelPath;
  if p = '' then
    Exit;
  if (Lv.ItemIndex >= 0) and not FHits[Lv.ItemIndex].IsDir then
    p := ExtractFileDir(p);
  if Assigned(FOnScan) then
    FOnScan(p);
end;

procedure TQuickPanel.HelpClick(Sender: TObject);
begin
  MessageDlg(_('Cú pháp tìm nhanh'),
    _('hop dong          tên có đủ các từ (không phân biệt hoa thường, gõ không dấu cũng được)') + LineEnding +
    _('"bao cao thang"   cả cụm có dấu cách') + LineEnding +
    _('*.bak  ~$*        mẫu tên (* nhiều ký tự, ? một ký tự)') + LineEnding +
    _('ext:pdf,docx      theo đuôi') + LineEnding +
    _('path:KeToan       đường dẫn chứa chữ này') + LineEnding +
    _('folder:  file:    chỉ thư mục / chỉ file') + LineEnding +
    _('size:>1gb  size:<10kb   theo dung lượng') + LineEnding +
    _('modified:>2026-01-01    sửa sau ngày') + LineEnding +
    _('!tam               loại tên có chữ này') + LineEnding + LineEnding +
    _('Windows: chạy tFolderAudit bằng Quyền quản trị để đọc nhanh qua MFT (vài giây cho cả triệu file, tự cập nhật). Ctrl+Shift+F mở thẻ này.'),
    mtInformation, [mbOK], 0);
end;

end.
