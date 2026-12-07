{ tFolderAudit – hộp thoại "Xuất sơ đồ cây thư mục" (dạng văn bản như lệnh tree /A, tree /F):
  chọn kiểu ký tự, gồm file, số cấp, dung lượng, sắp xếp → xem trước, sao chép hoặc lưu .txt. }
unit tfa_treetxtform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, StdCtrls, tfa_model;

procedure ShowTreeTextDialog(AOwner: TComponent; Root: TDirNode; ScanTime: TDateTime);

implementation

uses
  Dialogs, Clipbrd, Math, tfa_ui, tfa_treetxt, tfa_fmt, tfa_i18n, tfa_sys;

const
  PREVIEW_MAX = 3000;   // số dòng tối đa hiện trong khung xem trước (file lưu vẫn đầy đủ)

type
  TTreeTxtForm = class(TForm)
  private
    FRoot: TDirNode;
    FTime: TDateTime;
    RbAscii, RbBox: TRadioButton;
    ChkFiles, ChkSize, ChkBySize, ChkHeader: TCheckBox;
    CbDepth: TComboBox;
    Memo: TMemo;
    LblInfo: TLabel;
    BtnCopy, BtnSave, BtnClose: TTfaButton;
    function Opts: TTreeTxtOptions;
    procedure Rebuild(Sender: TObject);
    procedure CopyClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure CloseClick(Sender: TObject);
    function Build(L: TStrings): Integer;
  public
    constructor CreateDlg(AOwner: TComponent; Root: TDirNode; ScanTime: TDateTime);
  end;

constructor TTreeTxtForm.CreateDlg(AOwner: TComponent; Root: TDirNode; ScanTime: TDateTime);
var
  x0, y, w, i: Integer;
  l: TLabel;

  function Chk(const Cap: string; X, AW: Integer): TCheckBox;
  begin
    Result := TCheckBox.Create(Self);
    Result.Parent := Self;
    Result.Caption := Cap;
    Result.SetBounds(X, y, AW, S(22));
    Result.OnClick := @Rebuild;
  end;

begin
  inherited CreateNew(AOwner, 1);
  FRoot := Root;
  FTime := ScanTime;
  Caption := _('Xuất sơ đồ cây thư mục');
  BorderStyle := bsSizeable;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  x0 := S(16);
  w := S(760);
  ClientWidth := w + 2 * x0;
  y := S(12);
  l := TLabel.Create(Self);
  l.Parent := Self;
  l.ShowAccelChar := False;
  l.Font.Color := ClrMuted;
  l.Caption := _('Sơ đồ dạng văn bản như lệnh tree của Windows – dựng từ kết quả quét, không đọc lại ổ đĩa.');
  l.SetBounds(x0, y, w, S(20));
  Inc(y, S(28));
  RbAscii := TRadioButton.Create(Self);
  RbAscii.Parent := Self;
  RbAscii.Caption := _('Ký tự ASCII  +--- \--- |   (như tree /A – dán email, Notepad cũ)');
  RbAscii.SetBounds(x0, y, S(470), S(22));
  RbAscii.Checked := True;
  RbAscii.OnClick := @Rebuild;
  Inc(y, S(24));
  RbBox := TRadioButton.Create(Self);
  RbBox.Parent := Self;
  RbBox.Caption := _('Ký tự kẻ khung  ├─── └─── │   (như tree – dễ nhìn hơn)');
  RbBox.SetBounds(x0, y, S(470), S(22));
  RbBox.OnClick := @Rebuild;
  l := TLabel.Create(Self);
  l.Parent := Self;
  l.Caption := _('Số cấp');
  l.SetBounds(x0 + S(500), y - S(20), S(60), S(20));
  CbDepth := TComboBox.Create(Self);
  CbDepth.Parent := Self;
  CbDepth.Style := csDropDownList;
  CbDepth.Items.Add(_('Tất cả'));
  for i := 1 to 10 do
    CbDepth.Items.Add(IntToStr(i));
  CbDepth.ItemIndex := 0;
  CbDepth.SetBounds(x0 + S(570), y - S(24), S(110), S(26));
  CbDepth.OnChange := @Rebuild;
  Inc(y, S(30));
  ChkFiles := Chk(_('Gồm cả file (như tree /F)'), x0, S(230));
  ChkSize := Chk(_('Ghi dung lượng'), x0 + S(240), S(150));
  ChkBySize := Chk(_('Lớn trước (mặc định theo tên)'), x0 + S(400), S(230));
  ChkHeader := Chk(_('Dòng đầu'), x0 + S(640), S(120));
  ChkHeader.Checked := True;
  ChkHeader.Hint := _('Thư mục, thời điểm quét, số thư mục / file, tổng dung lượng');
  ChkHeader.ShowHint := True;
  Inc(y, S(30));
  Memo := TMemo.Create(Self);
  Memo.Parent := Self;
  Memo.SetBounds(x0, y, w, S(380));
  Memo.Anchors := [akLeft, akTop, akRight, akBottom];
  Memo.ReadOnly := True;
  Memo.ScrollBars := ssAutoBoth;
  Memo.WordWrap := False;
  {$IFDEF WINDOWS}Memo.Font.Name := 'Consolas';{$ELSE}Memo.Font.Name := 'Monospace';{$ENDIF}
  Memo.Font.Size := FS(9);
  Inc(y, S(388));
  LblInfo := TLabel.Create(Self);
  LblInfo.Parent := Self;
  LblInfo.ShowAccelChar := False;
  LblInfo.AutoSize := False;
  LblInfo.WordWrap := True;
  LblInfo.Font.Color := ClrMuted;
  LblInfo.SetBounds(x0, y, w, S(36));
  LblInfo.Anchors := [akLeft, akRight, akBottom];
  Inc(y, S(42));
  BtnClose := TTfaButton.Create(Self);
  BtnClose.Parent := Self;
  BtnClose.Kind := bkLight;
  BtnClose.Caption := _('Đóng');
  BtnClose.SetBounds(ClientWidth - x0 - S(110), y, S(110), S(36));
  BtnClose.Anchors := [akRight, akBottom];
  BtnClose.OnClick := @CloseClick;
  BtnSave := TTfaButton.Create(Self);
  BtnSave.Parent := Self;
  BtnSave.Kind := bkPrimary;
  BtnSave.Upper := True;
  BtnSave.Icon := 'file-down';
  BtnSave.Caption := _('Lưu .txt…');
  BtnSave.SetBounds(0, y, S(130), S(36));
  BtnSave.FitWidth;
  BtnSave.Left := BtnClose.Left - S(10) - BtnSave.Width;
  BtnSave.Anchors := [akRight, akBottom];
  BtnSave.OnClick := @SaveClick;
  BtnCopy := TTfaButton.Create(Self);
  BtnCopy.Parent := Self;
  BtnCopy.Kind := bkLight;
  BtnCopy.Icon := 'copy';
  BtnCopy.Caption := _('Sao chép');
  BtnCopy.SetBounds(0, y, S(120), S(36));
  BtnCopy.FitWidth;
  BtnCopy.Left := BtnSave.Left - S(10) - BtnCopy.Width;
  BtnCopy.Anchors := [akRight, akBottom];
  BtnCopy.OnClick := @CopyClick;
  ClientHeight := y + S(52);
  Rebuild(nil);
end;

function TTreeTxtForm.Opts: TTreeTxtOptions;
begin
  Result := DefaultTreeTxtOptions;
  Result.Ascii := RbAscii.Checked;
  Result.Files := ChkFiles.Checked;
  Result.ShowSize := ChkSize.Checked;
  Result.BySize := ChkBySize.Checked;
  Result.Header := ChkHeader.Checked;
  Result.MaxDepth := Max(0, CbDepth.ItemIndex);
end;

function TTreeTxtForm.Build(L: TStrings): Integer;
begin
  Screen.Cursor := crHourGlass;
  try
    Result := BuildTreeText(FRoot, Opts, FTime, L);
  finally
    Screen.Cursor := crDefault;
  end;
end;

procedure TTreeTxtForm.Rebuild(Sender: TObject);
var
  L, P: TStringList;
  n, i: Integer;
  info: string;
begin
  if (Memo = nil) or (LblInfo = nil) then
    Exit;   // đang dựng hộp thoại (tích sẵn ô chọn cũng gọi OnClick)
  L := TStringList.Create;
  P := TStringList.Create;
  try
    n := Build(L);
    for i := 0 to Min(L.Count, PREVIEW_MAX) - 1 do
      P.Add(L[i]);
    if L.Count > PREVIEW_MAX then
      P.Add(Format(_('… (xem trước %s / %s dòng – bản lưu / sao chép có đủ)'), [FmtInt(PREVIEW_MAX), FmtInt(L.Count)]));
    Memo.Lines.Assign(P);
    info := Format(_('%s dòng · %s mục'), [FmtInt(L.Count), FmtInt(n)]);
    if ChkFiles.Checked and (FRoot.TotalFiles > 200000) then
      info := info + ' · ' + Format(_('Cảnh báo: %s file – sơ đồ gồm file sẽ rất dài; nên giới hạn số cấp hoặc bỏ "Gồm cả file".'),
        [FmtInt(FRoot.TotalFiles)]);
    LblInfo.Caption := info;
    if ChkFiles.Checked and (FRoot.TotalFiles > 200000) then
      LblInfo.Font.Color := ClrWarn
    else
      LblInfo.Font.Color := ClrMuted;
  finally
    P.Free;
    L.Free;
  end;
end;

procedure TTreeTxtForm.CopyClick(Sender: TObject);
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    Build(L);
    Clipboard.AsText := L.Text;
    LblInfo.Caption := Format(_('Đã sao chép %s dòng.'), [FmtInt(L.Count)]);
  finally
    L.Free;
  end;
end;

procedure TTreeTxtForm.SaveClick(Sender: TObject);
var
  dlg: TSaveDialog;
  L: TStringList;
  nm: string;
begin
  dlg := TSaveDialog.Create(Self);
  try
    nm := ExtractFileName(ExcludeTrailingPathDelimiter(FRoot.FullPath));
    if (nm = '') or (Pos(':', nm) > 0) then
      nm := 'tree';
    dlg.FileName := SafeFileName(nm) + '_' + _('so-do-cay') + '.txt';
    dlg.Filter := _('Văn bản (*.txt)|*.txt|Tất cả (*.*)|*.*');
    dlg.DefaultExt := 'txt';
    dlg.Options := dlg.Options + [ofOverwritePrompt];
    if not dlg.Execute then
      Exit;
    L := TStringList.Create;
    try
      Build(L);
      SaveTreeText(L, dlg.FileName);
      LblInfo.Caption := _('Đã lưu: ') + dlg.FileName;
    finally
      L.Free;
    end;
  finally
    dlg.Free;
  end;
end;

procedure TTreeTxtForm.CloseClick(Sender: TObject);
begin
  ModalResult := mrClose;
end;

procedure ShowTreeTextDialog(AOwner: TComponent; Root: TDirNode; ScanTime: TDateTime);
var
  f: TTreeTxtForm;
begin
  if Root = nil then
  begin
    MessageDlg(_('Xuất sơ đồ cây thư mục'), _('Chưa có kết quả quét – chọn thư mục rồi bấm QUÉT trước.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  f := TTreeTxtForm.CreateDlg(AOwner, Root, ScanTime);
  try
    f.ShowModal;
  finally
    f.Free;
  end;
end;

end.
