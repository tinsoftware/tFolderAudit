{ tFolderAudit – hộp thoại "Xuất ma trận phân quyền": chọn định dạng, phạm vi (như đang hiển thị / đầy đủ),
  cột (họ tên, phòng ban, ghi chú), từng tài khoản (hàng) và thư mục (cột, cả nhánh), các phần của báo cáo.
  Có thể ghi nhớ lựa chọn vào hồ sơ phân quyền (thì màn hình cũng hiển thị như vậy). }
unit tfa_permexport;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, CheckLst, tfa_perm, tfa_pdfview;

type
  TPermExportFmt = (pefXlsx, pefHtml, pefCsv);

{ Full: bản đầy đủ đã sắp xếp (không bỏ mục ẩn). Opt: cách hiển thị hiện tại → trả về lựa chọn khi bấm Xuất. }
function PermExportDialog(AOwner: TComponent; Full: TPermMatrix; var Opt: TPermOptions; var Fmt: TPermExportFmt;
  out Remember: Boolean): Boolean;

implementation

uses
  Math, StrUtils, tfa_ui, tfa_permview, tfa_permpreview, tfa_permhtml, tfa_permcode, tfa_sys, tfa_fmt, tfa_i18n;

const
  PARTS: array[0..6] of string = ('legend', 'includes', 'groups', 'changes', 'risks', 'details', 'data');

type
  TPermExportForm = class(TForm)
  private
    FFull: TPermMatrix;
    FOpt: TPermOptions;
    RgFmt, RgScope: TRadioGroup;
    ChkName, ChkDept, ChkNote, ChkSize, ChkRemember: TCheckBox;
    ClUsers, ClDirs: TCheckListBox;
    ChkParts: array[0..6] of TCheckBox;
    RbCodeStd, RbCodeCustom: TRadioButton;
    LblCount: TLabel;
    FBusy: Boolean;
    View: TPdfPreviewView;
    Timer: TTimer;
    procedure SchedulePreview;
    procedure TimerTick(Sender: TObject);
    procedure OptChange(Sender: TObject);
    procedure OpenHtml(Sender: TObject);
    procedure ScopeClick(Sender: TObject);
    procedure DirCheck(Sender: TObject);
    procedure ListCheck(Sender: TObject);
    procedure AllClick(Sender: TObject);
    procedure OkClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure LoadLists(UseHidden: Boolean);
    procedure UpdateCount;
  public
    constructor CreateDlg(AOwner: TComponent; Full: TPermMatrix; const Opt: TPermOptions; Fmt: TPermExportFmt);
    function GetOpts(out Fmt: TPermExportFmt): TPermOptions;
  end;

function MkLbl(AParent: TWinControl; const Cap: string; X, Y: Integer; Bold: Boolean = False): TLabel;
begin
  Result := TLabel.Create(AParent);
  Result.Parent := AParent;
  Result.Caption := Cap;
  Result.ShowAccelChar := False;
  Result.Left := X;
  Result.Top := Y;
  if Bold then
  begin
    Result.Font.Name := UIFontHead;
    Result.Font.Style := [fsBold];
    Result.Font.Color := ClrInk;
  end;
end;

function MkChk(AParent: TWinControl; const Cap: string; X, Y, W: Integer; AChecked: Boolean): TCheckBox;
begin
  Result := TCheckBox.Create(AParent);
  Result.Parent := AParent;
  Result.Caption := Cap;
  Result.SetBounds(X, Y, W, S(22));
  Result.Checked := AChecked;
end;

constructor TPermExportForm.CreateDlg(AOwner: TComponent; Full: TPermMatrix; const Opt: TPermOptions;
  Fmt: TPermExportFmt);
var
  x0, x1, x2, y, y2, w, i: Integer;
  b: TTfaButton;
  pn: array[0..6] of string;
begin
  inherited CreateNew(AOwner, 1);
  FFull := Full;
  FOpt := Opt;
  Caption := _('Xuất ma trận phân quyền');
  BorderStyle := bsSizeable;
  BorderIcons := [biSystemMenu, biMaximize];
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  x0 := S(16);
  w := S(300);
  x1 := x0 + w + S(16);
  x2 := x1 + w + S(16);
  ClientWidth := x2 + w + S(16);
  y := S(12);

  RgFmt := TRadioGroup.Create(Self);
  RgFmt.Parent := Self;
  RgFmt.Caption := _('Định dạng');
  RgFmt.SetBounds(x0, y, w, S(100));
  RgFmt.Items.Add(_('Excel – bảng ma trận có màu (.xlsx)'));
  RgFmt.Items.Add(_('HTML – xem / in trên trình duyệt (.html)'));
  RgFmt.Items.Add(_('CSV – dạng dọc để lọc, pivot (.csv)'));
  RgFmt.ItemIndex := Ord(Fmt);
  RgScope := TRadioGroup.Create(Self);
  RgScope.Parent := Self;
  RgScope.Caption := _('Phạm vi');
  RgScope.SetBounds(x1, y, w, S(100));
  RgScope.Items.Add(_('Như đang hiển thị'));
  RgScope.Items.Add(_('Đầy đủ (hiện lại mục đang ẩn)'));
  RgScope.ItemIndex := 0;
  RgScope.OnClick := @ScopeClick;
  MkLbl(Self, _('Cột'), x2, y, True);
  ChkName := MkChk(Self, _('Họ tên'), x2, y + S(22), w, not PermHidesCol(Opt, 'name'));
  ChkDept := MkChk(Self, _('Phòng ban'), x2, y + S(46), w, not PermHidesCol(Opt, 'dept'));
  ChkNote := MkChk(Self, _('Ghi chú (loại tài khoản, bị vô hiệu hoá…)'), x2, y + S(70), w, not PermHidesCol(Opt, 'note'));
  ChkSize := MkChk(Self, _('Dung lượng ở tiêu đề thư mục'), x2, y + S(94), w, Full.HasSize and not PermHidesCol(Opt, 'size'));
  ChkSize.Enabled := Full.HasSize;
  if Full.HasSize then
    ChkSize.Hint := _('Dung lượng cả nhánh của từng thư mục, theo lần quét dung lượng lúc ') + FmtDate(Full.SizeTime)
  else
    ChkSize.Hint := _('Quét dung lượng cùng thư mục gốc này (nút QUÉT) để ghi dung lượng dưới tên từng thư mục');
  ChkSize.ShowHint := True;
  Inc(y, S(124));

  MkLbl(Self, _('Tài khoản (hàng) – bỏ chọn để không xuất'), x0, y, True);
  MkLbl(Self, _('Thư mục (cột) – bỏ chọn = bỏ cả nhánh'), x1, y, True);
  MkLbl(Self, _('Các phần của báo cáo'), x2, y, True);
  Inc(y, S(22));
  ClUsers := TCheckListBox.Create(Self);
  ClUsers.Parent := Self;
  ClUsers.SetBounds(x0, y, w, S(300));
  ClUsers.OnClickCheck := @ListCheck;
  ClDirs := TCheckListBox.Create(Self);
  ClDirs.Parent := Self;
  ClDirs.SetBounds(x1, y, w, S(300));
  ClDirs.OnClickCheck := @DirCheck;
  pn[0] := _('Chú giải (màu level, mã quyền)');
  pn[1] := _('Dòng "Bao gồm" (thư mục con chưa hiện)');
  pn[2] := _('Chú thích nhóm');
  pn[3] := _('Thay đổi so với lần kiểm tra trước');
  pn[4] := StringReplace(_('Ngoại lệ & rủi ro'), '&', '&&', []);
  pn[5] := _('Chi tiết quyền đặc biệt / bị từ chối (*, ✕)');
  pn[6] := _('Dữ liệu dạng dọc (sheet Excel)');
  y2 := y;
  for i := 0 to High(PARTS) do
  begin
    ChkParts[i] := MkChk(Self, pn[i], x2, y2, w, not PermOmits(Opt, PARTS[i]));
    Inc(y2, S(24));
  end;
  Inc(y2, S(10));
  with MkLbl(Self, _('Ma trận luôn được xuất. CSV chỉ gồm dữ liệu dạng dọc (theo hàng / cột đã chọn).'), x2, y2) do
  begin
    WordWrap := True;
    AutoSize := False;
    SetBounds(x2, y2, w, S(36));
    Font.Color := ClrMuted;
  end;
  Inc(y2, S(38));
  MkLbl(Self, _('Mã quyền trong báo cáo'), x2, y2, True);
  Inc(y2, S(20));
  RbCodeStd := TRadioButton.Create(Self);
  RbCodeStd.Parent := Self;
  RbCodeStd.Caption := _('Chuẩn icacls (F, M, RX, R, W)');
  RbCodeStd.SetBounds(x2, y2, w, S(22));
  Inc(y2, S(22));
  RbCodeCustom := TRadioButton.Create(Self);
  RbCodeCustom.Parent := Self;
  RbCodeCustom.Caption := _('Nhóm tự đặt – chú giải ghi rõ từng nhóm gồm mã icacls nào');
  RbCodeCustom.Hint := StringReplace(Trim(CodeMapToLines(Opt.CodeMap)), LineEnding, '  ·  ', [rfReplaceAll]);
  RbCodeCustom.ShowHint := True;
  RbCodeCustom.SetBounds(x2, y2, w, S(22));
  RbCodeCustom.Enabled := Opt.CodeMap <> '';
  if not RbCodeCustom.Enabled then
    RbCodeCustom.Caption := _('Nhóm tự đặt (chưa đặt – Hiển thị › Nhóm mã quyền tự đặt…)');
  RbCodeCustom.Checked := PermUsesAlias(Opt);
  RbCodeStd.Checked := not RbCodeCustom.Checked;
  RbCodeStd.OnClick := @OptChange;
  RbCodeCustom.OnClick := @OptChange;
  Inc(y, S(304));
  for i := 0 to 3 do
  begin
    b := TTfaButton.Create(Self);
    b.Parent := Self;
    b.Kind := bkLight;
    b.Tag := i;
    if i mod 2 = 0 then
      b.Caption := _('Chọn hết')
    else
      b.Caption := _('Bỏ hết');
    b.Height := S(26);
    b.FitWidth;
    b.SetBounds(IfThen(i < 2, x0, x1) + IfThen(i mod 2 = 1, S(110), 0), y, b.Width, S(26));
    b.OnClick := @AllClick;
  end;
  LblCount := MkLbl(Self, '', x0, y + S(34));
  LblCount.Font.Color := ClrMuted;
  Inc(y, S(60));
  ChkRemember := MkChk(Self, _('Ghi nhớ vào hồ sơ phân quyền (màn hình cũng hiển thị như vậy)'), x0, y, S(600), True);
  Inc(y, S(34));
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Kind := bkLight;
  b.Caption := _('Huỷ');
  b.Height := S(34);
  b.FitWidth;
  b.SetBounds(ClientWidth - S(16) - b.Width, y, b.Width, S(34));
  b.OnClick := @CancelClick;
  x0 := b.Left;
  b := TTfaButton.Create(Self);
  b.Parent := Self;
  b.Kind := bkPrimary;
  b.Upper := True;
  b.Icon := 'file-down';
  b.Caption := _('Xuất…');
  b.Height := S(34);
  b.FitWidth;
  b.SetBounds(x0 - S(10) - b.Width, y, b.Width, S(34));
  b.OnClick := @OkClick;
  ClientHeight := y + S(50);
  // xem trước bên phải
  x0 := ClientWidth;
  w := EnsureRange(Screen.WorkAreaWidth - x0 - S(40), S(320), S(560));   // vừa màn hình
  ClientWidth := x0 + w;
  for i := 0 to ControlCount - 1 do
    if (Controls[i] is TTfaButton) and (Controls[i].Top = y) then
    begin
      Controls[i].Left := Controls[i].Left + w;
      Controls[i].Anchors := [akRight, akBottom];
    end;
  View := TPdfPreviewView.Create(Self);
  View.Parent := Self;
  View.SetBounds(x0, S(8), w - S(8), y - S(16));
  View.Anchors := [akLeft, akTop, akRight, akBottom];
  View.OpenButton.Visible := True;
  View.OnOpenExternal := @OpenHtml;
  Constraints.MinWidth := Width;
  Constraints.MinHeight := Height;
  Timer := TTimer.Create(Self);
  Timer.Enabled := False;
  Timer.Interval := 250;
  Timer.OnTimer := @TimerTick;
  ChkName.OnClick := @OptChange;
  ChkDept.OnClick := @OptChange;
  ChkNote.OnClick := @OptChange;
  ChkSize.OnClick := @OptChange;
  for i := 0 to High(ChkParts) do
    ChkParts[i].OnClick := @OptChange;
  LoadLists(True);
end;

procedure TPermExportForm.SchedulePreview;
begin
  if Timer = nil then
    Exit;
  Timer.Enabled := False;
  Timer.Enabled := True;
end;

procedure TPermExportForm.OptChange(Sender: TObject);
begin
  SchedulePreview;
end;

procedure TPermExportForm.TimerTick(Sender: TObject);
var
  fmt: TPermExportFmt;
  m: TPermMatrix;
begin
  Timer.Enabled := False;
  try
    m := BuildPermView(FFull, GetOpts(fmt), True);
    try
      View.SetPreview(BuildPermPreview(m));
    finally
      m.Free;
    end;
  except
    on E: Exception do
      View.ShowMessageText(_('Không dựng được bản xem trước: ') + E.Message);
  end;
end;

procedure TPermExportForm.OpenHtml(Sender: TObject);
var
  fmt: TPermExportFmt;
  m: TPermMatrix;
  fn: string;
begin
  fn := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'tFolderAudit_xem_truoc_phan_quyen.html';
  Screen.Cursor := crHourGlass;
  try
    m := BuildPermView(FFull, GetOpts(fmt), True);
    try
      WritePermHtml(m, fn);
    finally
      m.Free;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  ShellOpen(fn);
end;

procedure TPermExportForm.LoadLists(UseHidden: Boolean);
var
  i: Integer;
  r: TPermRow;
  nm: string;
begin
  FBusy := True;
  try
    ClUsers.Items.BeginUpdate;
    ClUsers.Items.Clear;
    for i := 0 to High(FFull.Rows) do
    begin
      r := FFull.Rows[i];
      nm := FFull.RowName(r);
      if (nm <> '') and not SameText(nm, PermRowKey(r)) then
        nm := PermRowKey(r) + ' – ' + nm
      else
        nm := PermRowKey(r);
      ClUsers.Items.Add(nm);
      ClUsers.Checked[i] := not (UseHidden and SkipHasUser(FOpt.HiddenUsers, r.Sid, PermRowKey(r)));
    end;
    ClUsers.Items.EndUpdate;
    ClDirs.Items.BeginUpdate;
    ClDirs.Items.Clear;
    for i := 0 to High(FFull.Folders) do
    begin
      ClDirs.Items.Add(DupeString('    ', Max(0, FFull.Folders[i].Level - 1)) + FFull.Folders[i].Name);
      ClDirs.Checked[i] := not (UseHidden and SkipHasDir(FOpt.HiddenDirs, FFull.Folders[i].Rel));
    end;
    ClDirs.Items.EndUpdate;
  finally
    FBusy := False;
  end;
  UpdateCount;
end;

procedure TPermExportForm.UpdateCount;
var
  i, nu, nd: Integer;
begin
  SchedulePreview;
  nu := 0;
  for i := 0 to ClUsers.Count - 1 do
    if ClUsers.Checked[i] then
      Inc(nu);
  nd := 0;
  for i := 0 to ClDirs.Count - 1 do
    if ClDirs.Checked[i] then
      Inc(nd);
  LblCount.Caption := Format(_('Sẽ xuất %d / %d tài khoản · %d / %d thư mục'), [nu, ClUsers.Count, nd, ClDirs.Count]);
end;

procedure TPermExportForm.ScopeClick(Sender: TObject);
begin
  LoadLists(RgScope.ItemIndex = 0);
end;

{ bỏ chọn / chọn thư mục → cả nhánh con; chọn thư mục con → chọn lại các thư mục cha }
procedure TPermExportForm.DirCheck(Sender: TObject);
var
  i, k, p: Integer;
  isOn: Boolean;
begin
  if FBusy then
    Exit;
  i := ClDirs.ItemIndex;
  if (i < 0) or (i > High(FFull.Folders)) then
    Exit;
  if FFull.Folders[i].Rel = '' then
    ClDirs.Checked[i] := True;   // thư mục gốc luôn có
  isOn := ClDirs.Checked[i];
  FBusy := True;
  try
    k := i + 1;
    while (k <= High(FFull.Folders)) and (FFull.Folders[k].Level > FFull.Folders[i].Level) do
    begin
      ClDirs.Checked[k] := isOn;
      Inc(k);
    end;
    if isOn then
    begin
      p := FFull.Folders[i].Parent;
      while p >= 0 do
      begin
        ClDirs.Checked[p] := True;
        p := FFull.Folders[p].Parent;
      end;
    end;
  finally
    FBusy := False;
  end;
  RgScope.OnClick := nil;
  RgScope.ItemIndex := 0;
  RgScope.OnClick := @ScopeClick;
  UpdateCount;
end;

procedure TPermExportForm.ListCheck(Sender: TObject);
begin
  UpdateCount;
end;

procedure TPermExportForm.AllClick(Sender: TObject);
var
  i: Integer;
  cl: TCheckListBox;
begin
  if TTfaButton(Sender).Tag < 2 then
    cl := ClUsers
  else
    cl := ClDirs;
  for i := 0 to cl.Count - 1 do
    cl.Checked[i] := (TTfaButton(Sender).Tag mod 2 = 0) or ((cl = ClDirs) and (FFull.Folders[i].Rel = ''));
  UpdateCount;
end;

procedure TPermExportForm.OkClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

procedure TPermExportForm.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function TPermExportForm.GetOpts(out Fmt: TPermExportFmt): TPermOptions;
var
  i, p: Integer;
  s: string;
begin
  Result := FOpt;
  Fmt := TPermExportFmt(Max(0, RgFmt.ItemIndex));
  s := '';
  if not ChkName.Checked then
    s := ListAdd(s, 'name');
  if not ChkDept.Checked then
    s := ListAdd(s, 'dept');
  if not ChkNote.Checked then
    s := ListAdd(s, 'note');
  if FFull.HasSize and not ChkSize.Checked then
    s := ListAdd(s, 'size')
  else if not FFull.HasSize and PermHidesCol(FOpt, 'size') then
    s := ListAdd(s, 'size');   // giữ lựa chọn ẩn của người dùng
  Result.HideCols := s;
  s := '';
  for i := 0 to High(PARTS) do
    if not ChkParts[i].Checked then
      s := ListAdd(s, PARTS[i]);
  Result.OmitParts := s;
  Result.CodeCustom := RbCodeCustom.Checked and (FOpt.CodeMap <> '');
  s := '';
  for i := 0 to ClUsers.Count - 1 do
    if not ClUsers.Checked[i] then
      s := ListAdd(s, PermRowKey(FFull.Rows[i]));
  Result.HiddenUsers := s;
  // thư mục: chỉ ghi thư mục bỏ chọn cao nhất của mỗi nhánh
  s := '';
  for i := 0 to ClDirs.Count - 1 do
    if not ClDirs.Checked[i] then
    begin
      p := FFull.Folders[i].Parent;
      if (p < 0) or ClDirs.Checked[p] then
        s := ListAdd(s, NormRel(FFull.Folders[i].Rel));
    end;
  Result.HiddenDirs := s;
end;

function PermExportDialog(AOwner: TComponent; Full: TPermMatrix; var Opt: TPermOptions; var Fmt: TPermExportFmt;
  out Remember: Boolean): Boolean;
var
  f: TPermExportForm;
begin
  Remember := False;
  f := TPermExportForm.CreateDlg(AOwner, Full, Opt, Fmt);
  try
    Result := f.ShowModal = mrOk;
    if Result then
    begin
      Opt := f.GetOpts(Fmt);
      Remember := f.ChkRemember.Checked;
    end;
  finally
    f.Free;
  end;
end;

end.
