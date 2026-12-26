{ tFolderAudit – hộp thoại Xuất báo cáo: chọn hồ sơ, định dạng (HTML / PDF / CSV), thư mục lưu, tên file. }
unit tfa_exportform;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  tfa_model, tfa_report, tfa_profiles, tfa_manifest;

procedure ShowExportDialog(AOwner: TComponent; Root: TDirNode; const Info: TScanInfo; Profiles: TProfileList;
  Settings: TAppSettings);

implementation

uses
  Math, StrUtils, tfa_brand, tfa_fmt, tfa_ui, tfa_sys, tfa_html, tfa_pdf, tfa_cli, tfa_profileform, tfa_snapshot, tfa_styleform,
  tfa_pdfview, tfa_style, tfa_split, tfa_i18n, tfa_pro;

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
    CbSplit, CbSplitOut, CbPrev: TComboBox;
    ChkSummary, ChkPermX, ChkOwners, ChkManifest: TCheckBox;
    FRunning, FCancelMf: Boolean;
    FLocked: array of TControl;   // control bị tắt lúc đang xuất (bật lại khi xong)
    LblPrev: TLabel;
    FParts: TSplitParts;
    procedure SplitChange(Sender: TObject);
    procedure PrevChange(Sender: TObject);
    procedure PermXChange(Sender: TObject);
    procedure OwnersChange(Sender: TObject);
    procedure ManifestChange(Sender: TObject);
    procedure ManifestProg(DoneBytes, TotalBytes: Int64; const Path: string; var Cancel: Boolean);
    procedure RefreshParts;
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
    procedure LockUI(ALock: Boolean);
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
  // phần kết hợp dung lượng × phân quyền – lưu vào hồ sơ đang chọn (cùng ô ở Sửa hồ sơ…)
  ChkPermX := TCheckBox.Create(Self);
  ChkPermX.Parent := Self;
  ChkPermX.Caption := _('Kèm phân quyền (dung lượng × phân quyền)');
  ChkPermX.SetBounds(S(20), y + S(100), S(270), S(22));
  ChkPermX.Hint := _('Thêm phần kết hợp dung lượng × phân quyền vào báo cáo (chỉ đọc quyền, không sửa gì):') + LineEnding +
    _('dữ liệu nhóm chung (Everyone…) ghi / đọc được, ai ghi được thư mục từng nhóm dữ liệu, số tài khoản đọc / ghi từng thư mục.') + LineEnding +
    _('Dùng hồ sơ phân quyền đang chọn ở thẻ Phân quyền; độ sâu đọc quyền chỉnh ở Sửa hồ sơ…');
  ChkPermX.ShowHint := True;
  ChkOwners := TCheckBox.Create(Self);
  ChkOwners.Parent := Self;
  ChkOwners.Caption := _('Kèm dung lượng theo chủ sở hữu (chậm)');
  ChkOwners.SetBounds(S(20), y + S(124), S(270), S(22));
  ChkOwners.Hint := _('Đọc chủ sở hữu (Owner) của TỪNG FILE – mỗi file một lần gọi API: thư mục lớn / ổ mạng có thể mất nhiều phút.') + LineEnding +
    _('Báo cáo thêm bảng: chủ sở hữu · số file · dung lượng · tài khoản đã bị xoá. Chỉ đọc, không sửa gì.');
  ChkOwners.ShowHint := True;
  ChkManifest := TCheckBox.Create(Self);
  ChkManifest.Parent := Self;
  ChkManifest.Caption := _('Kèm danh mục SHA-256 (rất chậm)') + ProSuffix;
  ChkManifest.SetBounds(S(20), y + S(148), S(270), S(22));
  ChkManifest.Hint := _('Ghi thêm <tên>_sha256.csv và <tên>.sha256 cạnh báo cáo: mã băm SHA-256 của TỪNG FILE (đọc toàn bộ nội dung – rất chậm với dữ liệu lớn).') + LineEnding +
    _('Dùng để chứng minh dữ liệu không bị sửa (bàn giao, lưu trữ, kiểm toán); kiểm tra lại ở Công cụ › So sánh thư mục hoặc lệnh sha256sum -c.') + LineEnding + ProTag;
  ChkManifest.ShowHint := True;
  // tách file theo nhóm dữ liệu (mỗi nhóm dữ liệu / nhóm một báo cáo riêng)
  AddLabel(_('Tách theo nhóm dữ liệu'), S(300), y);
  CbSplit := TComboBox.Create(Self);
  CbSplit.Parent := Self;
  CbSplit.Style := csDropDownList;
  CbSplit.SetBounds(S(300), y + S(22), w - S(320), S(26));
  SplitModeItems(CbSplit.Items);
  CbSplit.ItemIndex := 0;
  CbSplit.Hint := _('Mỗi báo cáo riêng chỉ gồm thư mục của nhóm dữ liệu (kể cả nhóm con bên trong): dung lượng & phân quyền của riêng nhóm dữ liệu đó');
  CbSplit.ShowHint := True;
  CbSplit.OnChange := @SplitChange;
  CbSplitOut := TComboBox.Create(Self);
  CbSplitOut.Parent := Self;
  CbSplitOut.Style := csDropDownList;
  SplitOutItems(CbSplitOut.Items);
  CbSplitOut.ItemIndex := 0;
  CbSplitOut.SetBounds(S(300), y + S(52), w - S(320), S(26));
  CbSplitOut.Hint := _('Một file: phần tổng quan có mục lục kèm số trang; mỗi nhóm dữ liệu bắt đầu ở trang mới – in / gửi riêng từng phần được');
  CbSplitOut.ShowHint := True;
  CbSplitOut.OnChange := @SplitChange;
  ChkSummary := TCheckBox.Create(Self);
  ChkSummary.Parent := Self;
  ChkSummary.Caption := _('Kèm báo cáo tổng hợp');
  ChkSummary.SetBounds(S(300), y + S(84), w - S(320), S(22));
  ChkSummary.OnChange := @SplitChange;
  LblPrev := AddLabel(_('Xem trước:'), S(300), y + S(114), False);
  CbPrev := TComboBox.Create(Self);
  CbPrev.Parent := Self;
  CbPrev.Style := csDropDownList;
  CbPrev.SetBounds(S(300) + LblPrev.Width + S(8), y + S(110), w - S(328) - LblPrev.Width, S(26));
  CbPrev.OnChange := @PrevChange;

  y := y + S(178);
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
  AddLabel(_('Mẫu: {name} thư mục · {date} ngày · {time} giờ · {host} máy · {unit} nhóm dữ liệu (khi tách)'), S(20), y + S(52), False);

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
  if (SameText(GetEnvironmentVariable('TFA_DEMO'), 'exportsplit') or SameText(GetEnvironmentVariable('TFA_DEMO'), 'exportbook'))
    and CbSplit.Enabled then   // ảnh chụp tài liệu
  begin
    CbSplit.ItemIndex := 1;
    if SameText(GetEnvironmentVariable('TFA_DEMO'), 'exportbook') then
      CbSplitOut.ItemIndex := 1;
    SplitChange(nil);
    if CbPrev.Items.Count > 1 then
      CbPrev.ItemIndex := 1;
  end;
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
  pp: TReportProfile;
  err: string;
  info: TScanInfo;
begin
  Timer.Enabled := False;
  if FRunning or (CbProfile.ItemIndex < 0) then
    Exit;   // đang xuất (ProcessMessages) → không dựng xem trước chồng lên
  info := FInfo;
  info.Path := FRoot.FullPath;
  Screen.Cursor := crHourGlass;
  ReportPreviewMode := True;   // xem trước: bỏ phần đọc chủ sở hữu từng file (chỉ làm khi xuất)
  try
    if (CbSplit.ItemIndex > 0) and (CbSplitOut.ItemIndex = 1) and (Length(FParts) > 0) then
      pv := MakeBookPreview(FProfiles[CbProfile.ItemIndex], FRoot, info, CbSplit.ItemIndex, err)
    else if (CbPrev.ItemIndex > 0) and (CbPrev.ItemIndex <= Length(FParts)) then
    begin
      pp := PartProfile(FProfiles[CbProfile.ItemIndex], FParts[CbPrev.ItemIndex - 1]);
      try
        pv := MakeReportPreview(pp, FRoot, @info, err);
      finally
        pp.Free;
      end;
    end
    else
      pv := MakeReportPreview(FProfiles[CbProfile.ItemIndex], FRoot, @info, err);
  finally
    ReportPreviewMode := False;
    Screen.Cursor := crDefault;
  end;
  if pv <> nil then
    View.SetPreview(TPdfPreview(pv))
  else
    View.ShowMessageText(_('Không dựng được bản xem trước: ') + err);
end;

procedure TExportForm.StyleClick(Sender: TObject);
begin
  if FRunning or (CbProfile.ItemIndex < 0) then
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
    ReportPreviewMode := True;
    try
      rep := BuildReport(FRoot, FProfiles[CbProfile.ItemIndex], info);
    finally
      ReportPreviewMode := False;
    end;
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
  if p.SecUnits then s := s + _('nhóm dữ liệu (') + StringReplace(p.Units, ';', ', ', [rfReplaceAll]) + '), ';
  if p.SecPerm then s := s + Format(_('phân quyền tới level %d, '), [p.PermDepth]);
  if s <> '' then
    SetLength(s, Length(s) - 2);
  LblProfInfo.Caption := _('Gồm: ') + s + ' · ' + StyleSummary(p.Style, p.Landscape);
  CbSplit.OnChange := nil;
  CbSplitOut.OnChange := nil;
  ChkSummary.OnChange := nil;
  ChkPermX.OnChange := nil;
  ChkPermX.Checked := p.SecPerm;
  ChkPermX.OnChange := @PermXChange;
  ChkOwners.OnChange := nil;
  ChkOwners.Checked := p.SecOwners;
  ChkOwners.OnChange := @OwnersChange;
  ChkManifest.OnChange := nil;
  ChkManifest.Checked := p.SecManifest;
  ChkManifest.OnChange := @ManifestChange;
  CbSplit.ItemIndex := p.SplitBy;
  CbSplitOut.ItemIndex := Ord(p.SplitOneFile);
  ChkSummary.Checked := p.SplitSummary;
  CbSplit.OnChange := @SplitChange;
  CbSplitOut.OnChange := @SplitChange;
  ChkSummary.OnChange := @SplitChange;
  RefreshParts;
  SchedulePreview;
end;

procedure TExportForm.PermXChange(Sender: TObject);
begin
  if CbProfile.ItemIndex < 0 then
    Exit;
  FProfiles[CbProfile.ItemIndex].SecPerm := ChkPermX.Checked;
  FProfiles.SaveAll;
  ProfileChange(nil);   // cập nhật dòng "Gồm:" và xem trước
end;

procedure TExportForm.OwnersChange(Sender: TObject);
begin
  if CbProfile.ItemIndex < 0 then
    Exit;
  if ChkOwners.Checked and (FRoot.TotalFiles > 200000) and
    (MessageDlg(_('Dung lượng theo chủ sở hữu'), Format(_('Thư mục có %s file – đọc chủ sở hữu từng file có thể mất nhiều phút (ổ mạng còn lâu hơn). Vẫn bật?'),
    [FmtInt(FRoot.TotalFiles)]), mtWarning, [mbYes, mbNo], 0) <> mrYes) then
  begin
    ChkOwners.OnChange := nil;
    ChkOwners.Checked := False;
    ChkOwners.OnChange := @OwnersChange;
    Exit;
  end;
  FProfiles[CbProfile.ItemIndex].SecOwners := ChkOwners.Checked;
  FProfiles.SaveAll;
  ProfileChange(nil);
end;

procedure TExportForm.ManifestChange(Sender: TObject);
begin
  if CbProfile.ItemIndex < 0 then
    Exit;
  if ChkManifest.Checked and (MessageDlg(_('Danh mục SHA-256'), Format(_('Sẽ đọc toàn bộ nội dung %s file (%s) để tính mã băm – có thể mất rất lâu (ổ mạng còn lâu hơn). Vẫn bật?'),
    [FmtInt(FRoot.TotalFiles), FmtSize(FRoot.TotalSize)]), mtWarning, [mbYes, mbNo], 0) <> mrYes) then
  begin
    ChkManifest.OnChange := nil;
    ChkManifest.Checked := False;
    ChkManifest.OnChange := @ManifestChange;
    Exit;
  end;
  FProfiles[CbProfile.ItemIndex].SecManifest := ChkManifest.Checked;
  FProfiles.SaveAll;
end;

procedure TExportForm.ManifestProg(DoneBytes, TotalBytes: Int64; const Path: string; var Cancel: Boolean);
begin
  if TotalBytes > 0 then
    LblProfInfo.Caption := Format(_('Danh mục SHA-256: %s / %s (%d%%) – bấm Huỷ để dừng'), [FmtSize(DoneBytes), FmtSize(TotalBytes),
      Round(DoneBytes * 100.0 / TotalBytes)]) + LineEnding + Path
  else
    LblProfInfo.Caption := Path;
  Application.ProcessMessages;
  Cancel := FCancelMf;
end;

procedure TExportForm.RefreshParts;
var
  p: TReportProfile;
  i, keep: Integer;
  hasUnits: Boolean;
begin
  FParts := nil;
  CbPrev.Items.Clear;
  if CbProfile.ItemIndex < 0 then
    Exit;
  p := FProfiles[CbProfile.ItemIndex];
  hasUnits := Trim(p.Units) <> '';
  CbSplit.Enabled := hasUnits;
  if not hasUnits then
  begin
    CbSplit.Hint := _('Hồ sơ này chưa có nhóm dữ liệu – thêm ở Sửa hồ sơ… › Nhóm dữ liệu');
    ChkSummary.Enabled := False;
    CbSplitOut.Enabled := False;
    CbPrev.Items.Add(_('Báo cáo'));
    CbPrev.ItemIndex := 0;
    CbPrev.Enabled := False;
    Exit;
  end;
  FParts := SplitPartsFor(FRoot, p, CbSplit.ItemIndex);
  CbSplitOut.Enabled := CbSplit.ItemIndex > 0;
  ChkSummary.Enabled := (CbSplit.ItemIndex > 0) and (CbSplitOut.ItemIndex = 0);
  if (CbSplit.ItemIndex > 0) and (CbSplitOut.ItemIndex = 1) and (Length(FParts) > 0) then
  begin
    // một file: xem trước cả file (tổng quan + chi tiết từng nhóm dữ liệu)
    CbPrev.Items.Add(Format(_('Cả file (tổng quan + %d nhóm dữ liệu)'), [Length(FParts)]));
    CbPrev.ItemIndex := 0;
    CbPrev.Enabled := False;
    Exit;
  end;
  if CbSplit.ItemIndex = 0 then
    CbPrev.Items.Add(_('Báo cáo'))
  else
    CbPrev.Items.Add(Format(_('Tổng hợp (%d báo cáo riêng)'), [Length(FParts)]));
  for i := 0 to High(FParts) do
    CbPrev.Items.Add(FParts[i].Title + IfThen(FParts[i].Count > 1, Format(_(' (%d nhóm dữ liệu)'), [FParts[i].Count])));
  CbPrev.Enabled := Length(FParts) > 0;
  keep := 0;
  if (CbSplit.ItemIndex > 0) and not ChkSummary.Checked and (Length(FParts) > 0) then
    keep := 1;   // không kèm tổng hợp: xem trước báo cáo riêng đầu tiên
  CbPrev.ItemIndex := keep;
end;

procedure TExportForm.SplitChange(Sender: TObject);
begin
  RefreshParts;
  SchedulePreview;
end;

procedure TExportForm.PrevChange(Sender: TObject);
begin
  SchedulePreview;
end;

procedure TExportForm.EditProfClick(Sender: TObject);
var
  cur: string;
begin
  if FRunning then
    Exit;   // hồ sơ đang được dùng để xuất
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
  if FRunning then
  begin
    FCancelMf := True;   // đang đọc danh mục SHA-256 → dừng, báo cáo ghi phần đã có
    Exit;
  end;
  ModalResult := mrCancel;
end;

{ đang xuất: tắt mọi control trừ Huỷ (nhãn vẫn để hiện tiến độ) }
procedure TExportForm.LockUI(ALock: Boolean);
var
  i: Integer;
  c: TControl;
begin
  if ALock then
  begin
    FLocked := nil;
    for i := 0 to ControlCount - 1 do
    begin
      c := Controls[i];
      if (c = BtnCancel) or (c is TLabel) or not c.Enabled then
        Continue;
      c.Enabled := False;
      SetLength(FLocked, Length(FLocked) + 1);
      FLocked[High(FLocked)] := c;
    end;
  end
  else
  begin
    for i := 0 to High(FLocked) do
      FLocked[i].Enabled := True;
    FLocked := nil;
  end;
end;

procedure TExportForm.OkClick(Sender: TObject);
var
  p: TReportProfile;
  base, opened, msg: string;
  info: TScanInfo;
  done: TStringList;
  job: TExportJob;
  units: TUnitRowArray;
  i: Integer;
begin
  if FRunning or (CbProfile.ItemIndex < 0) then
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
  // ghi nhớ cách tách vào hồ sơ
  if CbSplit.Enabled and ((p.SplitBy <> CbSplit.ItemIndex) or (p.SplitSummary <> ChkSummary.Checked) or
    (p.SplitOneFile <> (CbSplitOut.ItemIndex = 1))) then
  begin
    p.SplitBy := CbSplit.ItemIndex;
    p.SplitSummary := ChkSummary.Checked;
    p.SplitOneFile := CbSplitOut.ItemIndex = 1;
    FProfiles.SaveAll;
  end;
  base := IncludeTrailingPathDelimiter(EdDir.Text) + ExpandOutName(Trim(EdName.Text), FRoot.FullPath);
  info := FInfo;
  info.Path := FRoot.FullPath;
  job := Default(TExportJob);
  if ChkHtml.Checked then
    job.HtmlFile := base + '.html';
  if ChkPdf.Checked then
    job.PdfFile := base + '.pdf';
  if ChkCsv.Checked then
    job.CsvFile := base + '.csv';
  if CbSplit.Enabled then
    job.Split := CbSplit.ItemIndex;
  job.Summary := ChkSummary.Checked;
  job.OneFile := CbSplitOut.ItemIndex = 1;
  if p.SecCompare then
    job.CmpFile := FindPrevSnapshot(FRoot.FullPath, info.ScanEnd);
  done := TStringList.Create;
  Screen.Cursor := crHourGlass;
  try
    try
      FRunning := True;
      FCancelMf := False;
      Timer.Enabled := False;
      LockUI(True);
      ExportManifestProgress := @ManifestProg;
      try
        RunExport(FRoot, p, info, job, done, units);
      finally
        ExportManifestProgress := nil;
        FRunning := False;
        LockUI(False);
      end;
    except
      on E: Exception do
      begin
        Screen.Cursor := crDefault;
        MessageDlg(AppName, _('Lỗi khi ghi báo cáo:') + LineEnding + E.Message, mtError, [mbOK], 0);
        done.Free;
        Exit;
      end;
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
    if ChkOpen.Checked and (done.Count > 0) and ((job.Split = SPLIT_NONE) or job.OneFile) then
    begin
      opened := done[0];
      ShellOpen(opened);
    end
    else if ChkOpen.Checked and (done.Count > 0) then
      RevealInExplorer(done[0])   // tách nhiều file: mở thư mục
    else if done.Count > 0 then
    begin
      msg := '';
      for i := 0 to Min(done.Count, 14) - 1 do
        msg := msg + ExtractFileName(done[i]) + LineEnding;
      if done.Count > 14 then
        msg := msg + Format(_('… và %d file khác'), [done.Count - 14]) + LineEnding;
      if QuestionDlg(AppName, Format(_('Đã xuất %d file vào %s:'), [done.Count, ExtractFileDir(done[0])]) + LineEnding +
        msg, mtInformation, [mrYes, _('Mở thư mục'), mrOk, _('Đóng'), 'IsDefault'], 0) = mrYes then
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
