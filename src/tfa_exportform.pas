{ tFolderAudit – hộp thoại Xuất báo cáo: chọn hồ sơ, định dạng (HTML / PDF / CSV), thư mục lưu, tên file. }
unit tfa_exportform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  tfa_model, tfa_report, tfa_profiles;

procedure ShowExportDialog(AOwner: TComponent; Root: TDirNode; const Info: TScanInfo; Profiles: TProfileList;
  Settings: TAppSettings);

implementation

uses
  Math, tfa_brand, tfa_fmt, tfa_ui, tfa_sys, tfa_html, tfa_pdf, tfa_cli, tfa_profileform, tfa_snapshot, tfa_styleform,
  tfa_pdfview, tfa_style, tfa_i18n;

type
  { TExportForm }
  TExportForm = class(TForm)
  private
    FRoot: TDirNode;
    FInfo: TScanInfo;
    FProfiles: TProfileList;
    FSettings: TAppSettings;
    CbProfile: TComboBox;
    LblProfInfo: TLabel;
    EdDir, EdName: TEdit;
    ChkHtml, ChkPdf, ChkCsv, ChkOpen: TCheckBox;
    BtnOk, BtnCancel, BtnEditProf, BtnDir, BtnStyle: TTfaButton;
    View: TPdfPreviewView;
    Timer: TTimer;
    procedure SchedulePreview;
    procedure TimerTick(Sender: TObject);
    procedure StyleClick(Sender: TObject);
    procedure OpenHtmlPreview(Sender: TObject);
    procedure FillProfiles(const Sel: string);
    procedure ProfileChange(Sender: TObject);
    procedure EditProfClick(Sender: TObject);
    procedure DirClick(Sender: TObject);
    procedure OkClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    function AddLabel(const Cap: string; X, Y: Integer; Bold: Boolean = True): TLabel;
  public
    constructor CreateDlg(AOwner: TComponent; Root: TDirNode; const Info: TScanInfo; Profiles: TProfileList;
      Settings: TAppSettings);
  end;

function TExportForm.AddLabel(const Cap: string; X, Y: Integer; Bold: Boolean): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := Self;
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
    Result.Font.Color := ClrMuted;
end;

constructor TExportForm.CreateDlg(AOwner: TComponent; Root: TDirNode; const Info: TScanInfo;
  Profiles: TProfileList; Settings: TAppSettings);
var
  y, w: Integer;
  lbl: TLabel;
begin
  inherited CreateNew(AOwner, 1);
  FRoot := Root;
  FInfo := Info;
  FProfiles := Profiles;
  FSettings := Settings;
  Caption := _('Xuất báo cáo – ') + AppName;
  BorderStyle := bsSizeable;
  BorderIcons := [biSystemMenu, biMaximize];
  Position := poOwnerFormCenter;
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := clWhite;
  w := S(560);
  ClientWidth := w;

  y := S(16);
  lbl := AddLabel(_('Thư mục báo cáo'), S(20), y);
  lbl := AddLabel(Root.FullPath, S(20), y + S(20), False);
  lbl.Font.Color := ClrText;
  lbl.AutoSize := False;
  lbl.Width := w - S(40);
  lbl.Hint := Root.FullPath;
  lbl.ShowHint := True;
  lbl := AddLabel(Format(_('%s · %s file · %s thư mục'), [FmtSize(Root.TotalSize), FmtInt(Root.TotalFiles),
    FmtInt(Root.TotalDirs)]), S(20), y + S(38), False);

  y := y + S(70);
  AddLabel(_('Hồ sơ báo cáo'), S(20), y);
  CbProfile := TComboBox.Create(Self);
  CbProfile.Parent := Self;
  CbProfile.Style := csDropDownList;
  CbProfile.SetBounds(S(20), y + S(22), w - S(300), S(26));
  CbProfile.OnChange := @ProfileChange;
  BtnEditProf := TTfaButton.Create(Self);
  BtnEditProf.Parent := Self;
  BtnEditProf.Icon := 'settings-2';
  BtnEditProf.Caption := _('Sửa hồ sơ…');
  BtnEditProf.SetBounds(w - S(270), y + S(20), S(120), S(30));
  BtnEditProf.OnClick := @EditProfClick;
  BtnStyle := TTfaButton.Create(Self);
  BtnStyle.Parent := Self;
  BtnStyle.Icon := 'palette';
  BtnStyle.Caption := _('Trình bày…');
  BtnStyle.Hint := _('Phông chữ, cỡ chữ, khổ giấy, lề, màu của hồ sơ này');
  BtnStyle.ShowHint := True;
  BtnStyle.SetBounds(w - S(142), y + S(20), S(122), S(30));
  BtnStyle.OnClick := @StyleClick;
  LblProfInfo := AddLabel('', S(20), y + S(54), False);
  LblProfInfo.AutoSize := False;
  LblProfInfo.WordWrap := True;
  LblProfInfo.SetBounds(S(20), y + S(54), w - S(40), S(36));

  y := y + S(100);
  AddLabel(_('Định dạng'), S(20), y);
  ChkHtml := TCheckBox.Create(Self);
  ChkHtml.Parent := Self;
  ChkHtml.Caption := _('HTML (xem trên trình duyệt, gửi email)');
  ChkHtml.SetBounds(S(20), y + S(22), S(300), S(22));
  ChkHtml.Checked := Settings.FmtHtml;
  ChkPdf := TCheckBox.Create(Self);
  ChkPdf.Parent := Self;
  ChkPdf.Caption := _('PDF (in, lưu hồ sơ)');
  ChkPdf.SetBounds(S(20), y + S(46), S(300), S(22));
  ChkPdf.Checked := Settings.FmtPdf;
  ChkCsv := TCheckBox.Create(Self);
  ChkCsv.Parent := Self;
  ChkCsv.Caption := _('CSV (toàn bộ cây – mở bằng Excel)');
  ChkCsv.SetBounds(S(20), y + S(70), S(300), S(22));
  ChkCsv.Checked := Settings.FmtCsv;

  y := y + S(104);
  AddLabel(_('Lưu vào thư mục'), S(20), y);
  EdDir := TEdit.Create(Self);
  EdDir.Parent := Self;
  EdDir.SetBounds(S(20), y + S(22), w - S(140), S(26));
  EdDir.Text := Settings.ExportDir;
  if EdDir.Text = '' then
    EdDir.Text := IncludeTrailingPathDelimiter(GetUserDir) + 'Documents';
  BtnDir := TTfaButton.Create(Self);
  BtnDir.Parent := Self;
  BtnDir.Icon := 'folder-open';
  BtnDir.Caption := _('Chọn…');
  BtnDir.SetBounds(w - S(110), y + S(20), S(90), S(30));
  BtnDir.OnClick := @DirClick;

  y := y + S(60);
  AddLabel(_('Tên file (không cần đuôi)'), S(20), y);
  EdName := TEdit.Create(Self);
  EdName.Parent := Self;
  EdName.SetBounds(S(20), y + S(22), w - S(40), S(26));
  EdName.Text := 'tFolderAudit_{name}_{date}';
  AddLabel(_('Mẫu: {name} tên thư mục · {date} ngày · {time} giờ · {host} tên máy'), S(20), y + S(52), False);

  y := y + S(80);
  ChkOpen := TCheckBox.Create(Self);
  ChkOpen.Parent := Self;
  ChkOpen.Caption := _('Mở báo cáo sau khi xuất');
  ChkOpen.SetBounds(S(20), y, S(300), S(22));
  ChkOpen.Checked := Settings.OpenAfter;

  y := y + S(40);
  BtnCancel := TTfaButton.Create(Self);
  BtnCancel.Parent := Self;
  BtnCancel.Caption := _('Huỷ');
  BtnCancel.SetBounds(w - S(130), y, S(110), S(36));
  BtnCancel.OnClick := @CancelClick;
  BtnOk := TTfaButton.Create(Self);
  BtnOk.Parent := Self;
  BtnOk.Kind := bkPrimary;
  BtnOk.Upper := True;
  BtnOk.Icon := 'file-down';
  BtnOk.Caption := _('Xuất báo cáo');
  BtnOk.SetBounds(w - S(310), y, S(170), S(36));
  BtnOk.OnClick := @OkClick;
  ClientHeight := Max(y + S(56), Min(S(760), Screen.WorkAreaHeight - S(80)));
  ClientWidth := Min(w + S(640), Screen.WorkAreaWidth - S(40));
  Constraints.MinWidth := w + S(300);
  Constraints.MinHeight := y + S(56);

  // ---- xem trước trực tiếp (bên phải) ----
  View := TPdfPreviewView.Create(Self);
  View.Parent := Self;
  View.SetBounds(w, S(8), ClientWidth - w - S(8), ClientHeight - S(16));
  View.Anchors := [akLeft, akTop, akRight, akBottom];
  View.OpenButton.Visible := True;
  View.OnOpenExternal := @OpenHtmlPreview;
  Timer := TTimer.Create(Self);
  Timer.Enabled := False;
  Timer.Interval := 200;
  Timer.OnTimer := @TimerTick;

  FillProfiles(Settings.LastProfile);
end;

procedure TExportForm.SchedulePreview;
begin
  if View = nil then
    Exit;
  Timer.Enabled := False;
  Timer.Enabled := True;
end;

procedure TExportForm.TimerTick(Sender: TObject);
var
  pv: TObject;
  err: string;
  info: TScanInfo;
begin
  Timer.Enabled := False;
  if CbProfile.ItemIndex < 0 then
    Exit;
  info := FInfo;
  info.Path := FRoot.FullPath;
  Screen.Cursor := crHourGlass;
  try
    pv := MakeReportPreview(FProfiles[CbProfile.ItemIndex], FRoot, @info, err);
  finally
    Screen.Cursor := crDefault;
  end;
  if pv <> nil then
    View.SetPreview(TPdfPreview(pv))
  else
    View.ShowMessageText(_('Không dựng được bản xem trước: ') + err);
end;

procedure TExportForm.StyleClick(Sender: TObject);
begin
  if CbProfile.ItemIndex < 0 then
    Exit;
  if EditReportStyle(Self, FProfiles[CbProfile.ItemIndex], FRoot) then
  begin
    FProfiles.SaveAll;
    ProfileChange(nil);
  end;
end;

{ HTML không vẽ được trong khung – mở bản HTML tạm trên trình duyệt }
procedure TExportForm.OpenHtmlPreview(Sender: TObject);
var
  rep: TReport;
  info: TScanInfo;
  fn: string;
begin
  if CbProfile.ItemIndex < 0 then
    Exit;
  info := FInfo;
  info.Path := FRoot.FullPath;
  fn := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'tFolderAudit_xem_truoc.html';
  Screen.Cursor := crHourGlass;
  try
    rep := BuildReport(FRoot, FProfiles[CbProfile.ItemIndex], info);
    try
      if rep.P.SecCompare then
        AttachCompare(rep, FRoot, FindPrevSnapshot(FRoot.FullPath, info.ScanEnd));
      WriteHtmlReport(rep, fn);
    finally
      rep.Free;
    end;
  finally
    Screen.Cursor := crDefault;
  end;
  ShellOpen(fn);
end;

procedure TExportForm.FillProfiles(const Sel: string);
var
  i, k: Integer;
begin
  CbProfile.Items.Clear;
  for i := 0 to FProfiles.Count - 1 do
    CbProfile.Items.Add(FProfiles[i].Name);
  k := FProfiles.IndexOf(Sel);
  if k < 0 then
    k := 0;
  if CbProfile.Items.Count > 0 then
    CbProfile.ItemIndex := k;
  ProfileChange(nil);
end;

procedure TExportForm.ProfileChange(Sender: TObject);
var
  p: TReportProfile;
  s: string;
begin
  if CbProfile.ItemIndex < 0 then
    Exit;
  p := FProfiles[CbProfile.ItemIndex];
  s := '';
  if p.SecDrive then s := s + _('ổ đĩa, ');
  if p.SecSummary then s := s + _('tóm tắt, ');
  if p.SecAdvice then s := s + _('khuyến nghị, ');
  if p.SecTree then s := s + Format(_('cây %d cấp, '), [p.TreeDepth]);
  if p.SecTopDirs then s := s + Format(_('top %d thư mục, '), [p.TopDirs]);
  if p.SecTopFiles then s := s + Format('top %d file, ', [p.TopFiles]);
  if p.SecTypes then s := s + _('loại file, ');
  if p.SecAge then s := s + _('tuổi file, ');
  if p.SecDenied then s := s + _('thư mục không đọc được, ');
  if p.SecUnits then s := s + _('đơn vị báo cáo (') + StringReplace(p.Units, ';', ', ', [rfReplaceAll]) + '), ';
  if s <> '' then
    SetLength(s, Length(s) - 2);
  LblProfInfo.Caption := _('Gồm: ') + s + ' · ' + StyleSummary(p.Style, p.Landscape);
  SchedulePreview;
end;

procedure TExportForm.EditProfClick(Sender: TObject);
var
  cur: string;
begin
  cur := '';
  if CbProfile.ItemIndex >= 0 then
    cur := FProfiles[CbProfile.ItemIndex].Name;
  cur := ShowProfileEditor(Self, FProfiles, cur, FRoot.FullPath);
  FillProfiles(cur);
end;

procedure TExportForm.DirClick(Sender: TObject);
var
  dlg: TSelectDirectoryDialog;
begin
  dlg := TSelectDirectoryDialog.Create(Self);
  try
    dlg.Title := _('Chọn thư mục lưu báo cáo');
    if DirectoryExists(EdDir.Text) then
      dlg.InitialDir := EdDir.Text;
    if dlg.Execute then
      EdDir.Text := dlg.FileName;
  finally
    dlg.Free;
  end;
end;

procedure TExportForm.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TExportForm.OkClick(Sender: TObject);
var
  p: TReportProfile;
  rep: TReport;
  base, fn, opened: string;
  info: TScanInfo;
  done: TStringList;
begin
  if CbProfile.ItemIndex < 0 then
    Exit;
  if not (ChkHtml.Checked or ChkPdf.Checked or ChkCsv.Checked) then
  begin
    MessageDlg(AppName, _('Chọn ít nhất một định dạng (HTML, PDF hoặc CSV).'), mtInformation, [mbOK], 0);
    Exit;
  end;
  if Trim(EdName.Text) = '' then
    EdName.Text := 'tFolderAudit_{name}_{date}';
  if not ForceDirectories(EdDir.Text) then
  begin
    MessageDlg(AppName, _('Không tạo / ghi được thư mục:') + LineEnding + EdDir.Text, mtWarning, [mbOK], 0);
    Exit;
  end;
  p := FProfiles[CbProfile.ItemIndex];
  base := IncludeTrailingPathDelimiter(EdDir.Text) + ExpandOutName(Trim(EdName.Text), FRoot.FullPath);
  info := FInfo;
  info.Path := FRoot.FullPath;
  done := TStringList.Create;
  Screen.Cursor := crHourGlass;
  try
    rep := BuildReport(FRoot, p, info);
    if p.SecCompare then
      AttachCompare(rep, FRoot, FindPrevSnapshot(FRoot.FullPath, info.ScanEnd));
    try
      try
        if ChkHtml.Checked then
        begin
          fn := base + '.html';
          WriteHtmlReport(rep, fn);
          done.Add(fn);
        end;
        if ChkPdf.Checked then
        begin
          fn := base + '.pdf';
          WritePdfReport(rep, fn);
          done.Add(fn);
        end;
        if ChkCsv.Checked then
        begin
          fn := base + '.csv';
          WriteCsv(FRoot, fn, p.CsvSep);
          done.Add(fn);
          if Length(rep.Units) > 0 then
          begin
            fn := base + '_units.csv';
            WriteUnitsCsv(rep.Units, fn, p.CsvSep);
            done.Add(fn);
          end;
        end;
      except
        on E: Exception do
        begin
          Screen.Cursor := crDefault;
          MessageDlg(AppName, _('Lỗi khi ghi ') + fn + ':' + LineEnding + E.Message, mtError, [mbOK], 0);
          Exit;
        end;
      end;
    finally
      rep.Free;
    end;
  finally
    Screen.Cursor := crDefault;
    FSettings.LastProfile := p.Name;
    FSettings.ExportDir := EdDir.Text;
    FSettings.FmtHtml := ChkHtml.Checked;
    FSettings.FmtPdf := ChkPdf.Checked;
    FSettings.FmtCsv := ChkCsv.Checked;
    FSettings.OpenAfter := ChkOpen.Checked;
    FSettings.Save;
  end;
  try
    if ChkOpen.Checked and (done.Count > 0) then
    begin
      opened := done[0];
      if ChkPdf.Checked and not ChkHtml.Checked then
        opened := base + '.pdf';
      ShellOpen(opened);
    end
    else if done.Count > 0 then
    begin
      if QuestionDlg(AppName, _('Đã xuất:') + LineEnding + done.Text, mtInformation,
        [mrYes, _('Mở thư mục'), mrOk, _('Đóng'), 'IsDefault'], 0) = mrYes then
        RevealInExplorer(done[0]);
    end;
  finally
    done.Free;
  end;
  ModalResult := mrOk;
end;

procedure ShowExportDialog(AOwner: TComponent; Root: TDirNode; const Info: TScanInfo; Profiles: TProfileList;
  Settings: TAppSettings);
var
  f: TExportForm;
begin
  f := TExportForm.CreateDlg(AOwner, Root, Info, Profiles, Settings);
  try
    f.ShowModal;
  finally
    f.Free;
  end;
end;

end.
