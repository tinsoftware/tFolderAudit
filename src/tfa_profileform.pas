{ tFolderAudit – trình sửa bộ hồ sơ báo cáo: thêm / nhân bản / xoá hồ sơ, chọn phần báo cáo, giới hạn,
  thông tin đơn vị (tên, người lập, logo), khổ PDF, dấu phân cách CSV. Lưu vào thư mục profiles\*.ini. }
unit tfa_profileform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, Spin,
  tfa_profiles;

{ trả về tên hồ sơ đang chọn khi đóng }
function ShowProfileEditor(AOwner: TComponent; Profiles: TProfileList; const Current: string): string;

implementation

uses
  tfa_brand, tfa_ui, tfa_report;

type
  { TProfileForm }
  TProfileForm = class(TForm)
  private
    FProfiles: TProfileList;
    FWork: TProfileList;   // bản sao để sửa, bấm Lưu mới ghi
    FCur: Integer;
    FLoading: Boolean;
    LbList: TListBox;
    BtnNew, BtnDup, BtnDel, BtnSave, BtnCancel, BtnLogo: TTfaButton;
    EdName, EdTitle, EdOrg, EdAuthor, EdLogo: TEdit;
    MmNotes: TMemo;
    ChkUnits, ChkUnitsRest: TCheckBox;
    MmUnits: TMemo;
    ChkDrive, ChkSummary, ChkAdvice, ChkTree, ChkTopDirs, ChkTopFiles, ChkTypes, ChkAge, ChkDenied,
      ChkAlloc, ChkLandscape: TCheckBox;
    SpDepth, SpTopDirs, SpTopFiles, SpTopTypes, SpOld, SpWarn: TSpinEdit;
    FsMinPct: TFloatSpinEdit;
    CbSep: TComboBox;
    function Lbl(const Cap: string; X, Y: Integer; Bold: Boolean = False; AParent: TWinControl = nil): TLabel;
    function Ed(X, Y, W: Integer): TEdit;
    function Chk(const Cap: string; X, Y: Integer): TCheckBox;
    function Sp(X, Y, AMin, AMax: Integer): TSpinEdit;
    procedure FillList;
    procedure LoadCur;
    procedure StoreCur;
    procedure ListClick(Sender: TObject);
    procedure NewClick(Sender: TObject);
    procedure DupClick(Sender: TObject);
    procedure DelClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure LogoClick(Sender: TObject);
    procedure NameChange(Sender: TObject);
    function UniqueName(const Base: string): string;
  public
    Selected: string;
    constructor CreateDlg(AOwner: TComponent; Profiles: TProfileList; const Current: string);
    destructor Destroy; override;
  end;

function TProfileForm.Lbl(const Cap: string; X, Y: Integer; Bold: Boolean; AParent: TWinControl): TLabel;
begin
  Result := TLabel.Create(Self);
  if AParent = nil then
    AParent := Self;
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
  end
  else
    Result.Font.Color := ClrText;
end;

function TProfileForm.Ed(X, Y, W: Integer): TEdit;
begin
  Result := TEdit.Create(Self);
  Result.Parent := Self;
  Result.SetBounds(X, Y, W, S(26));
end;

function TProfileForm.Chk(const Cap: string; X, Y: Integer): TCheckBox;
begin
  Result := TCheckBox.Create(Self);
  Result.Parent := Self;
  Result.Caption := Cap;
  Result.SetBounds(X, Y, S(260), S(22));
end;

function TProfileForm.Sp(X, Y, AMin, AMax: Integer): TSpinEdit;
begin
  Result := TSpinEdit.Create(Self);
  Result.Parent := Self;
  Result.MinValue := AMin;
  Result.MaxValue := AMax;
  Result.SetBounds(X, Y, S(80), S(26));
end;

constructor TProfileForm.CreateDlg(AOwner: TComponent; Profiles: TProfileList; const Current: string);
var
  i, x0, x1, x2, y, lw: Integer;
  p: TReportProfile;
begin
  inherited CreateNew(AOwner, 1);
  FProfiles := Profiles;
  FWork := TProfileList.Create;
  for i := 0 to Profiles.Count - 1 do
  begin
    p := TReportProfile.Create;
    p.Assign(Profiles[i]);
    FWork.Add(p);
  end;
  Caption := 'Hồ sơ báo cáo – ' + AppName;
  BorderStyle := bsDialog;
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := 9;
  Color := clWhite;
  ClientWidth := S(920);
  ClientHeight := S(740);

  // cột trái: danh sách
  Lbl('Bộ hồ sơ', S(16), S(14), True);
  LbList := TListBox.Create(Self);
  LbList.Parent := Self;
  LbList.SetBounds(S(16), S(38), S(220), S(440));
  LbList.OnClick := @ListClick;
  BtnNew := TTfaButton.Create(Self);
  BtnNew.Parent := Self;
  BtnNew.Icon := 'plus';
  BtnNew.Caption := 'Thêm';
  BtnNew.SetBounds(S(16), S(486), S(106), S(32));
  BtnNew.OnClick := @NewClick;
  BtnDup := TTfaButton.Create(Self);
  BtnDup.Parent := Self;
  BtnDup.Icon := 'copy';
  BtnDup.Caption := 'Nhân bản';
  BtnDup.SetBounds(S(130), S(486), S(106), S(32));
  BtnDup.OnClick := @DupClick;
  BtnDel := TTfaButton.Create(Self);
  BtnDel.Parent := Self;
  BtnDel.Icon := 'trash-2';
  BtnDel.Caption := 'Xoá hồ sơ';
  BtnDel.SetBounds(S(16), S(524), S(220), S(32));
  BtnDel.OnClick := @DelClick;

  // cột phải: thông tin
  x0 := S(260);
  lw := S(110);
  x1 := x0 + lw;
  y := S(14);
  Lbl('Thông tin', x0, y, True);
  Inc(y, S(26));
  Lbl('Tên hồ sơ', x0, y + S(4));
  EdName := Ed(x1, y, S(470));
  EdName.OnChange := @NameChange;
  Inc(y, S(32));
  Lbl('Tiêu đề', x0, y + S(4));
  EdTitle := Ed(x1, y, S(470));
  Inc(y, S(32));
  Lbl('Đơn vị', x0, y + S(4));
  EdOrg := Ed(x1, y, S(220));
  Lbl('Người lập', x1 + S(232), y + S(4));
  EdAuthor := Ed(x1 + S(310), y, S(160));
  Inc(y, S(32));
  Lbl('Logo đơn vị', x0, y + S(4));
  EdLogo := Ed(x1, y, S(370));
  BtnLogo := TTfaButton.Create(Self);
  BtnLogo.Parent := Self;
  BtnLogo.Icon := 'image';
  BtnLogo.Caption := 'Chọn…';
  BtnLogo.SetBounds(x1 + S(378), y - S(2), S(92), S(30));
  BtnLogo.OnClick := @LogoClick;
  Inc(y, S(32));
  Lbl('Ghi chú cuối', x0, y + S(4));
  MmNotes := TMemo.Create(Self);
  MmNotes.Parent := Self;
  MmNotes.SetBounds(x1, y, S(470), S(46));
  MmNotes.ScrollBars := ssAutoVertical;

  Inc(y, S(58));
  x2 := x0 + S(310);
  Lbl('Phần báo cáo', x0, y, True);
  Lbl('Giới hạn', x2, y, True);
  Inc(y, S(26));
  ChkDrive := Chk('Tổng quan ổ đĩa', x0, y);
  Lbl('Cảnh báo ổ dùng trên (%)', x2, y + S(3));
  SpWarn := Sp(x2 + S(220), y, 50, 100);
  Inc(y, S(28));
  ChkSummary := Chk('Tóm tắt (số liệu chính)', x0, y);
  Lbl('Số cấp cây thư mục', x2, y + S(3));
  SpDepth := Sp(x2 + S(220), y, 1, 12);
  Inc(y, S(28));
  ChkAdvice := Chk('Nhận xét && khuyến nghị', x0, y);
  Lbl('Bỏ thư mục nhỏ hơn (% tổng)', x2, y + S(3));
  FsMinPct := TFloatSpinEdit.Create(Self);
  FsMinPct.Parent := Self;
  FsMinPct.DecimalPlaces := 1;
  FsMinPct.MinValue := 0;
  FsMinPct.MaxValue := 50;
  FsMinPct.Increment := 0.5;
  FsMinPct.SetBounds(x2 + S(220), y, S(80), S(26));
  Inc(y, S(28));
  ChkTree := Chk('Cây thư mục', x0, y);
  Lbl('Số thư mục lớn nhất', x2, y + S(3));
  SpTopDirs := Sp(x2 + S(220), y, 5, 500);
  Inc(y, S(28));
  ChkTopDirs := Chk('Thư mục chứa nhiều dữ liệu nhất', x0, y);
  Lbl('Số file lớn nhất', x2, y + S(3));
  SpTopFiles := Sp(x2 + S(220), y, 5, 1000);
  Inc(y, S(28));
  ChkTopFiles := Chk('File lớn nhất', x0, y);
  Lbl('Số loại file', x2, y + S(3));
  SpTopTypes := Sp(x2 + S(220), y, 5, 200);
  Inc(y, S(28));
  ChkTypes := Chk('Theo loại file', x0, y);
  Lbl('File cũ hơn (năm) → lưu trữ', x2, y + S(3));
  SpOld := Sp(x2 + S(220), y, 1, 20);
  Inc(y, S(28));
  ChkAge := Chk('Theo tuổi file', x0, y);
  Lbl('Dấu phân cách CSV', x2, y + S(3));
  CbSep := TComboBox.Create(Self);
  CbSep.Parent := Self;
  CbSep.Style := csDropDownList;
  CbSep.Items.Add('; (Excel VN)');
  CbSep.Items.Add(', (dấu phẩy)');
  CbSep.Items.Add('Tab');
  CbSep.SetBounds(x2 + S(220), y, S(130), S(26));
  Inc(y, S(28));
  ChkDenied := Chk('Thư mục không đọc được', x0, y);
  ChkAlloc := Chk('Thêm cột "Trên đĩa"', x2, y);
  Inc(y, S(28));
  ChkLandscape := Chk('PDF khổ ngang (A4 ngang)', x2, y);

  // đơn vị báo cáo
  Inc(y, S(40));
  Lbl('Đơn vị báo cáo (phòng ban…)', x0, y, True);
  ChkUnits := Chk('Thêm phần "Theo đơn vị báo cáo"', x2, y - S(2));
  Inc(y, S(24));
  Lbl('Mỗi dòng một thư mục, tính từ thư mục được quét. * = mọi thư mục con.', x0, y).Font.Color := ClrMuted;
  Inc(y, S(20));
  Lbl('VD:  Kế toán   ·   Kinh doanh\*   (từng nhóm KD1, KD2…)   ·   Dự án\2026\*   ·   *  (mọi thư mục cấp 1)', x0, y).Font.Color := ClrMuted;
  Inc(y, S(24));
  MmUnits := TMemo.Create(Self);
  MmUnits.Parent := Self;
  MmUnits.ScrollBars := ssAutoVertical;
  MmUnits.SetBounds(x0, y, S(300), S(92));
  ChkUnitsRest := Chk('Thêm dòng "Phần còn lại"', x2, y);
  Lbl('(dữ liệu không thuộc đơn vị nào – để tổng các dòng = 100%)', x2, y + S(24)).Font.Color := ClrMuted;

  BtnCancel := TTfaButton.Create(Self);
  BtnCancel.Parent := Self;
  BtnCancel.Caption := 'Huỷ';
  BtnCancel.SetBounds(ClientWidth - S(126), ClientHeight - S(52), S(110), S(36));
  BtnCancel.OnClick := @CancelClick;
  BtnSave := TTfaButton.Create(Self);
  BtnSave.Parent := Self;
  BtnSave.Kind := bkPrimary;
  BtnSave.Upper := True;
  BtnSave.Icon := 'save';
  BtnSave.Caption := 'Lưu hồ sơ';
  BtnSave.SetBounds(ClientWidth - S(286), ClientHeight - S(52), S(150), S(36));
  BtnSave.OnClick := @SaveClick;

  FCur := -1;
  FillList;
  i := FWork.IndexOf(Current);
  if i < 0 then
    i := 0;
  if FWork.Count > 0 then
  begin
    LbList.ItemIndex := i;
    FCur := i;
    LoadCur;
  end;
end;

destructor TProfileForm.Destroy;
begin
  FWork.Free;
  inherited Destroy;
end;

procedure TProfileForm.FillList;
var
  i, k: Integer;
begin
  k := LbList.ItemIndex;
  LbList.Items.BeginUpdate;
  try
    LbList.Items.Clear;
    for i := 0 to FWork.Count - 1 do
      LbList.Items.Add(FWork[i].Name);
  finally
    LbList.Items.EndUpdate;
  end;
  if (k >= 0) and (k < LbList.Count) then
    LbList.ItemIndex := k;
end;

procedure TProfileForm.LoadCur;
var
  p: TReportProfile;
begin
  if (FCur < 0) or (FCur >= FWork.Count) then
    Exit;
  FLoading := True;
  try
    p := FWork[FCur];
    EdName.Text := p.Name;
    EdTitle.Text := p.Title;
    EdOrg.Text := p.Org;
    EdAuthor.Text := p.Author;
    EdLogo.Text := p.LogoFile;
    MmNotes.Text := p.Notes;
    ChkDrive.Checked := p.SecDrive;
    ChkSummary.Checked := p.SecSummary;
    ChkAdvice.Checked := p.SecAdvice;
    ChkTree.Checked := p.SecTree;
    ChkTopDirs.Checked := p.SecTopDirs;
    ChkTopFiles.Checked := p.SecTopFiles;
    ChkTypes.Checked := p.SecTypes;
    ChkAge.Checked := p.SecAge;
    ChkDenied.Checked := p.SecDenied;
    ChkUnits.Checked := p.SecUnits;
    ChkUnitsRest.Checked := p.UnitsRest;
    MmUnits.Text := StringReplace(p.Units, ';', LineEnding, [rfReplaceAll]);
    ChkAlloc.Checked := p.ShowAlloc;
    ChkLandscape.Checked := p.Landscape;
    SpDepth.Value := p.TreeDepth;
    FsMinPct.Value := p.TreeMinPct;
    SpTopDirs.Value := p.TopDirs;
    SpTopFiles.Value := p.TopFiles;
    SpTopTypes.Value := p.TopTypes;
    SpOld.Value := p.OldYears;
    SpWarn.Value := p.WarnUsedPct;
    case p.CsvSep of
      ',': CbSep.ItemIndex := 1;
      #9: CbSep.ItemIndex := 2;
    else
      CbSep.ItemIndex := 0;
    end;
  finally
    FLoading := False;
  end;
end;

procedure TProfileForm.StoreCur;
var
  p: TReportProfile;
  sl: TStringList;
begin
  if (FCur < 0) or (FCur >= FWork.Count) then
    Exit;
  p := FWork[FCur];
  if Trim(EdName.Text) <> '' then
    p.Name := Trim(EdName.Text);
  p.Title := EdTitle.Text;
  p.Org := EdOrg.Text;
  p.Author := EdAuthor.Text;
  p.LogoFile := EdLogo.Text;
  p.Notes := MmNotes.Text;
  p.SecDrive := ChkDrive.Checked;
  p.SecSummary := ChkSummary.Checked;
  p.SecAdvice := ChkAdvice.Checked;
  p.SecTree := ChkTree.Checked;
  p.SecTopDirs := ChkTopDirs.Checked;
  p.SecTopFiles := ChkTopFiles.Checked;
  p.SecTypes := ChkTypes.Checked;
  p.SecAge := ChkAge.Checked;
  p.SecDenied := ChkDenied.Checked;
  p.SecUnits := ChkUnits.Checked;
  p.UnitsRest := ChkUnitsRest.Checked;
  sl := SplitUnitSpec(MmUnits.Text);
  try
    sl.Delimiter := ';';
    sl.StrictDelimiter := True;
    p.Units := sl.DelimitedText;
  finally
    sl.Free;
  end;
  p.ShowAlloc := ChkAlloc.Checked;
  p.Landscape := ChkLandscape.Checked;
  p.TreeDepth := SpDepth.Value;
  p.TreeMinPct := FsMinPct.Value;
  p.TopDirs := SpTopDirs.Value;
  p.TopFiles := SpTopFiles.Value;
  p.TopTypes := SpTopTypes.Value;
  p.OldYears := SpOld.Value;
  p.WarnUsedPct := SpWarn.Value;
  case CbSep.ItemIndex of
    1: p.CsvSep := ',';
    2: p.CsvSep := #9;
  else
    p.CsvSep := ';';
  end;
end;

procedure TProfileForm.ListClick(Sender: TObject);
begin
  if LbList.ItemIndex = FCur then
    Exit;
  StoreCur;
  FCur := LbList.ItemIndex;
  FillList;
  LbList.ItemIndex := FCur;
  LoadCur;
end;

procedure TProfileForm.NameChange(Sender: TObject);
begin
  if FLoading or (FCur < 0) or (Trim(EdName.Text) = '') then
    Exit;
  FWork[FCur].Name := Trim(EdName.Text);
  LbList.Items[FCur] := FWork[FCur].Name;
end;

function TProfileForm.UniqueName(const Base: string): string;
var
  n: Integer;
begin
  Result := Base;
  n := 2;
  while FWork.IndexOf(Result) >= 0 do
  begin
    Result := Base + ' ' + IntToStr(n);
    Inc(n);
  end;
end;

procedure TProfileForm.NewClick(Sender: TObject);
var
  p: TReportProfile;
begin
  StoreCur;
  p := TReportProfile.Create;
  p.Name := UniqueName('Hồ sơ mới');
  FCur := FWork.Add(p);
  FillList;
  LbList.ItemIndex := FCur;
  LoadCur;
  EdName.SetFocus;
  EdName.SelectAll;
end;

procedure TProfileForm.DupClick(Sender: TObject);
var
  p: TReportProfile;
begin
  if FCur < 0 then
    Exit;
  StoreCur;
  p := TReportProfile.Create;
  p.Assign(FWork[FCur]);
  p.Name := UniqueName(FWork[FCur].Name + ' (bản sao)');
  FCur := FWork.Add(p);
  FillList;
  LbList.ItemIndex := FCur;
  LoadCur;
end;

procedure TProfileForm.DelClick(Sender: TObject);
begin
  if FCur < 0 then
    Exit;
  if FWork.Count <= 1 then
  begin
    MessageDlg(AppName, 'Cần giữ lại ít nhất một hồ sơ.', mtInformation, [mbOK], 0);
    Exit;
  end;
  if QuestionDlg('Xoá hồ sơ', 'Xoá hồ sơ "' + FWork[FCur].Name + '"?', mtConfirmation,
    [mrYes, 'Xoá', mrCancel, 'Huỷ', 'IsDefault'], 0) <> mrYes then
    Exit;
  FWork.Delete(FCur);
  if FCur >= FWork.Count then
    FCur := FWork.Count - 1;
  FillList;
  LbList.ItemIndex := FCur;
  LoadCur;
end;

procedure TProfileForm.LogoClick(Sender: TObject);
var
  dlg: TOpenDialog;
begin
  dlg := TOpenDialog.Create(Self);
  try
    dlg.Title := 'Chọn logo đơn vị';
    dlg.Filter := 'Ảnh PNG / JPG|*.png;*.jpg;*.jpeg|Mọi file|*.*';
    if dlg.Execute then
      EdLogo.Text := dlg.FileName;
  finally
    dlg.Free;
  end;
end;

procedure TProfileForm.SaveClick(Sender: TObject);
var
  i, j: Integer;
  p: TReportProfile;
begin
  StoreCur;
  for i := 0 to FWork.Count - 1 do
    for j := i + 1 to FWork.Count - 1 do
      if SameText(FWork[i].Name, FWork[j].Name) then
      begin
        MessageDlg(AppName, 'Hai hồ sơ trùng tên: "' + FWork[i].Name + '". Hãy đổi tên một hồ sơ.', mtWarning,
          [mbOK], 0);
        Exit;
      end;
  FProfiles.Clear;
  for i := 0 to FWork.Count - 1 do
  begin
    p := TReportProfile.Create;
    p.Assign(FWork[i]);
    FProfiles.Add(p);
  end;
  try
    FProfiles.SaveAll;
  except
    on E: Exception do
      MessageDlg(AppName, 'Không lưu được hồ sơ: ' + E.Message, mtError, [mbOK], 0);
  end;
  if FCur >= 0 then
    Selected := FWork[FCur].Name;
  ModalResult := mrOk;
end;

procedure TProfileForm.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function ShowProfileEditor(AOwner: TComponent; Profiles: TProfileList; const Current: string): string;
var
  f: TProfileForm;
begin
  Result := Current;
  f := TProfileForm.CreateDlg(AOwner, Profiles, Current);
  try
    if f.ShowModal = mrOk then
      Result := f.Selected;
  finally
    f.Free;
  end;
end;

end.
