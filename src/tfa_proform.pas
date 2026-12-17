{ tFolderAudit – hộp thoại "Kích hoạt Pro": tình trạng (dùng thử / đã kích hoạt / hết hạn), mã máy,
  kích hoạt online bằng mã ngắn hoặc offline bằng mã dài / file .lic, gỡ mã khỏi máy. }
unit tfa_proform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, ExtCtrls, tfa_pro;

procedure ShowProActivate(AOwner: TComponent);
{ thông báo tính năng PRO bị khoá + nút "Kích hoạt Pro…" }
procedure ProLockedDlg(F: TProFeat);

implementation

uses
  Dialogs, Clipbrd, LCLIntf, tfa_ui, tfa_i18n, tfa_license, tkit_license, tfa_brand;

type
  TProForm = class(TForm)
  private
    LblState, LblInfo, LblMid, LblMsg: TLabel;
    Memo: TMemo;
    procedure Refresh;
    procedure Msg(const S: string; C: TColor);
    procedure ActivateClick(Sender: TObject);
    procedure FileClick(Sender: TObject);
    procedure PasteClick(Sender: TObject);
    procedure CopyMidClick(Sender: TObject);
    procedure RemoveClick(Sender: TObject);
    procedure BuyClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
  public
    constructor CreateDlg(AOwner: TComponent);
  end;

constructor TProForm.CreateDlg(AOwner: TComponent);
var
  hd: TTfaHeader;
  x0, w, y, bx: Integer;
  l: TLabel;
  f: TProFeat;
  feats: string;

  function Lbl(const Cap: string; AY, H: Integer; Muted: Boolean = False): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := Self;
    Result.ShowAccelChar := False;
    Result.AutoSize := False;
    Result.WordWrap := True;
    Result.Caption := Cap;
    if Muted then
      Result.Font.Color := ClrMuted;
    Result.SetBounds(x0, AY, w, H);
  end;

  function Btn(const Cap, Ic: string; X, AY: Integer; Ev: TNotifyEvent; K: TBtnKind = bkLight): TTfaButton;
  begin
    Result := TTfaButton.Create(Self);
    Result.Parent := Self;
    Result.Kind := K;
    Result.Icon := Ic;
    Result.Caption := Cap;
    Result.FitWidth;
    Result.SetBounds(X, AY, Result.Width, S(32));
    Result.OnClick := Ev;
  end;

begin
  inherited CreateNew(AOwner, 1);
  Caption := _('Kích hoạt Pro') + ' – ' + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  x0 := S(20);
  w := S(640);
  ClientWidth := w + 2 * x0;
  hd := TTfaHeader.Create(Self);
  hd.Parent := Self;
  hd.Align := alTop;
  hd.SubTitle := _('Kích hoạt Pro');
  y := hd.Height + S(12);
  LblState := Lbl('', y, S(24));
  LblState.Font.Style := [fsBold];
  LblState.Font.Size := FS(11);
  Inc(y, S(28));
  LblInfo := Lbl('', y, S(40), True);
  Inc(y, S(44));
  LblMid := Lbl('', y, S(22));
  Btn(_('Chép mã máy'), 'copy', x0 + w - S(150), y - S(5), @CopyMidClick).Left := x0 + w - S(150);
  Inc(y, S(34));
  l := Lbl(_('Nhập mã ngắn TFA-… hoặc mã tKit Trọn bộ TKS-… (mở Pro mọi app tKit) để kích hoạt online, hoặc dán mã dài TFA1- / TKS1-… / mở file .lic để kích hoạt không cần mạng.'),
    y, S(40));
  l.Font.Color := ClrInk;
  Inc(y, S(44));
  Memo := TMemo.Create(Self);
  Memo.Parent := Self;
  Memo.SetBounds(x0, y, w, S(76));
  Memo.ScrollBars := ssAutoVertical;
  Memo.WordWrap := True;
  Memo.Font.Name := 'Consolas';
  Inc(y, S(84));
  bx := x0;
  bx := Btn(_('Kích hoạt'), 'key', bx, y, @ActivateClick, bkPrimary).BoundsRect.Right + S(8);
  bx := Btn(_('Mở file .lic…'), 'folder-open', bx, y, @FileClick).BoundsRect.Right + S(8);
  bx := Btn(_('Dán'), 'clipboard', bx, y, @PasteClick).BoundsRect.Right + S(8);
  Btn(_('Gỡ mã khỏi máy này'), 'trash-2', bx, y, @RemoveClick);
  Inc(y, S(40));
  LblMsg := Lbl('', y, S(40));
  Inc(y, S(44));
  feats := '';
  for f := Low(TProFeat) to High(TProFeat) do
  begin
    if feats <> '' then
      feats := feats + ' · ';
    feats := feats + ProFeatName(f);
  end;
  l := Lbl(_('Tính năng PRO:') + ' ' + feats, y, S(84), True);
  Inc(y, S(90));
  Btn(_('Mua / gia hạn Pro'), 'shopping-cart', x0, y, @BuyClick, bkOk);
  with Btn(_('Đóng'), 'x', 0, y, @CloseClick) do
    Left := x0 + w - Width;
  ClientHeight := y + S(48);
  Refresh;
end;

procedure TProForm.Msg(const S: string; C: TColor);
begin
  LblMsg.Font.Color := C;
  LblMsg.Caption := S;
end;

procedure TProForm.Refresh;
var
  L: TLicense;
  s: string;
begin
  LblState.Caption := ProStatusText;
  case ProState of
    psLicensed: LblState.Font.Color := ClrOk;
    psTrial: LblState.Font.Color := ClrPrimary;
  else
    LblState.Font.Color := ClrDanger;
  end;
  if CurrentLicense(L) then
  begin
    s := Format(_('Số mã %s · cấp ngày %s · %s'), [L.Id, FormatDateTime('dd"/"mm"/"yyyy', L.Issued), PlanName(L.Plan)]);
    if L.Updates > 0 then
      s := s + ' · ' + Format(_('cập nhật tới %s'), [FormatDateTime('dd"/"mm"/"yyyy', L.Updates)]);
    if L.Mid <> '' then
      s := s + LineEnding + _('Đã kích hoạt online cho máy này.')
    else
      s := s + LineEnding + _('Mã offline – dùng theo số máy đã mua (không gắn máy cụ thể).');
    LblInfo.Caption := s;
  end
  else
    LblInfo.Caption := Format(_('Chưa có mã kích hoạt. Dùng thử Pro %d ngày tính từ lần chạy đầu; sau đó các tính năng PRO khoá lại, phần miễn phí vẫn dùng bình thường.'),
      [TRIAL_DAYS]);
  LblMid.Caption := _('Mã máy này:') + ' ' + MachineId + '   (' + MachineName + ')   · ' + _('với mã TKS:') + ' ' + KitSuiteMachineId;
end;

procedure TProForm.ActivateClick(Sender: TObject);
var
  t, err: string;
  L: TLicense;
  ok: Boolean;
begin
  t := Trim(Memo.Text);
  if t = '' then
  begin
    Msg(_('Hãy nhập hoặc dán mã kích hoạt.'), ClrDanger);
    Exit;
  end;
  Msg(_('Đang kích hoạt…'), ClrMuted);
  Application.ProcessMessages;
  Screen.Cursor := crHourGlass;
  try
    if IsShortKey(t) then
      ok := ActivateOnline(t, L, err)
    else if IsLongLicense(t) then
      ok := InstallLicense(t, L, err)
    else
    begin
      ok := False;
      err := _('Mã không đúng dạng: mã ngắn TFA- / TKS-XXXX-XXXX-XXXX-XXXX hoặc mã dài bắt đầu bằng TFA1- / TKS1-.');
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  if ok then
  begin
    Memo.Clear;
    Refresh;
    Msg(Format(_('Đã kích hoạt Pro cho %s. Cảm ơn bạn đã ủng hộ tinsoftware!'), [L.Org]), ClrOk);
  end
  else
    Msg(err, ClrDanger);
end;

procedure TProForm.FileClick(Sender: TObject);
var
  od: TOpenDialog;
  L: TLicense;
  err: string;
begin
  od := TOpenDialog.Create(Self);
  try
    od.Filter := _('Mã kích hoạt') + ' (*.lic;*.txt)|*.lic;*.txt|' + _('Tất cả') + '|*';
    if not od.Execute then
      Exit;
    if InstallLicense(od.FileName, L, err) then
    begin
      Refresh;
      Msg(Format(_('Đã kích hoạt Pro cho %s. Cảm ơn bạn đã ủng hộ tinsoftware!'), [L.Org]), ClrOk);
    end
    else
      Msg(err, ClrDanger);
  finally
    od.Free;
  end;
end;

procedure TProForm.PasteClick(Sender: TObject);
begin
  Memo.Text := Trim(Clipboard.AsText);
end;

procedure TProForm.CopyMidClick(Sender: TObject);
begin
  Clipboard.AsText := MachineId;
  Msg(_('Đã chép mã máy.'), ClrOk);
end;

procedure TProForm.RemoveClick(Sender: TObject);
var
  L: TLicense;
  m: string;
begin
  if not CurrentLicense(L) then
  begin
    Msg(_('Máy này chưa có mã kích hoạt.'), ClrMuted);
    Exit;
  end;
  if MessageDlg(AppName, _('Gỡ mã kích hoạt Pro khỏi máy này? Các tính năng PRO sẽ khoá lại.'), mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes then
    Exit;
  Screen.Cursor := crHourGlass;
  try
    RemoveLicense(m);
  finally
    Screen.Cursor := crDefault;
  end;
  Refresh;
  if m = '' then
    m := _('Đã gỡ mã kích hoạt.');
  Msg(m, ClrMuted);
end;

procedure TProForm.BuyClick(Sender: TObject);
begin
  OpenURL(LICENSE_BUY_URL);
end;

procedure TProForm.CloseClick(Sender: TObject);
begin
  ModalResult := mrClose;
end;

procedure ShowProActivate(AOwner: TComponent);
var
  f: TProForm;
begin
  f := TProForm.CreateDlg(AOwner);
  try
    f.ShowModal;
  finally
    f.Free;
  end;
end;

procedure ProLockedDlg(F: TProFeat);
begin
  if QuestionDlg(AppName, ProLockedMsg(F), mtInformation,
    [mrYes, _('Kích hoạt Pro…'), mrCancel, _('Đóng')], 0) = mrYes then
    ShowProActivate(Application.MainForm);
end;

end.
