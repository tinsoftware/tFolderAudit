{ tFolderAudit – hộp thoại chọn thư mục nhóm dữ liệu: cây thư mục con của thư mục gốc (tải dần khi mở nhánh),
  chọn một hoặc nhiều (Ctrl / Shift), tuỳ chọn "lấy các thư mục con (\*)". Trả về đường dẫn tương đối so với gốc. }
unit tfa_folderpick;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, ComCtrls;

{ Root: thư mục gốc (thư mục được quét). Kết quả: các dòng "Kế toán", "Dự án\2026\*" (thêm vào Paths).
  Root có thể đổi trong hộp thoại → trả lại qua tham số var. }
function PickUnitFolders(AOwner: TComponent; var Root: string; Multi: Boolean; Paths: TStrings): Boolean;

implementation

uses
  StrUtils, tfa_ui, tfa_brand, tfa_i18n;

type
  TFolderPickForm = class(TForm)
  private
    FRoot: string;
    LblRoot: TLabel;
    Tree: TTreeView;
    ChkKids: TCheckBox;
    BtnOk, BtnCancel, BtnRoot: TTfaButton;
    procedure FillRoot;
    procedure AddKids(Node: TTreeNode; const Dir: string);
    procedure TreeExpanding(Sender: TObject; Node: TTreeNode; var AllowExpansion: Boolean);
    procedure TreeDblClick(Sender: TObject);
    procedure RootClick(Sender: TObject);
    procedure OkClick(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    function NodeRel(Node: TTreeNode): string;
  public
    constructor CreateDlg(AOwner: TComponent; const ARoot: string; Multi: Boolean);
  end;

const
  SKIP_DIRS = ';$recycle.bin;system volume information;$windows.~bt;$windows.~ws;';

function HasSubDir(const Dir: string): Boolean;
var
  sr: TSearchRec;
begin
  Result := False;
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faDirectory or faHidden or faSysFile, sr) = 0 then
  try
    repeat
      if (sr.Attr and faDirectory <> 0) and (sr.Name <> '.') and (sr.Name <> '..') then
        Exit(True);
    until FindNext(sr) <> 0;
  finally
    FindClose(sr);
  end;
end;

constructor TFolderPickForm.CreateDlg(AOwner: TComponent; const ARoot: string; Multi: Boolean);
var
  lbl: TLabel;
  pnl: TPanel;
begin
  inherited CreateNew(AOwner, 1);
  FRoot := ExcludeTrailingPathDelimiter(ARoot);
  Caption := IfThen(Multi, _('Chọn các thư mục làm nhóm dữ liệu'), _('Chọn thư mục nhóm dữ liệu'));
  Font.Name := UIFontBody;
  Font.Size := FS(9);
  Color := ClrBg;
  Position := poOwnerFormCenter;
  BorderStyle := bsSizeable;
  Width := S(520);
  Height := S(560);

  pnl := TPanel.Create(Self);
  pnl.Parent := Self;
  pnl.Align := alTop;
  pnl.Height := S(64);
  pnl.BevelOuter := bvNone;
  pnl.Color := ClrBg;
  lbl := TLabel.Create(Self);
  lbl.Parent := pnl;
  lbl.SetBounds(S(14), S(10), S(400), S(18));
  lbl.Caption := _('Thư mục gốc (thư mục được quét):');
  lbl.Font.Color := ClrMuted;
  LblRoot := TLabel.Create(Self);
  LblRoot.Parent := pnl;
  LblRoot.SetBounds(S(14), S(30), S(380), S(20));
  LblRoot.Font.Style := [fsBold];
  LblRoot.AutoSize := False;
  LblRoot.Anchors := [akLeft, akTop, akRight];
  BtnRoot := TTfaButton.Create(Self);
  BtnRoot.Parent := pnl;
  BtnRoot.Kind := bkLight;
  BtnRoot.Icon := 'folder-open';
  BtnRoot.Caption := _('Đổi…');
  BtnRoot.SetBounds(pnl.Width - S(100), S(20), S(86), S(30));
  BtnRoot.Anchors := [akTop, akRight];
  BtnRoot.OnClick := @RootClick;
  LblRoot.Width := pnl.Width - S(124);

  pnl := TPanel.Create(Self);
  pnl.Parent := Self;
  pnl.Align := alBottom;
  pnl.Height := S(96);
  pnl.BevelOuter := bvNone;
  pnl.Color := ClrBg;
  ChkKids := TCheckBox.Create(Self);
  ChkKids.Parent := pnl;
  ChkKids.SetBounds(S(14), S(8), S(480), S(22));
  ChkKids.Caption := _('Lấy từng thư mục con của thư mục đã chọn làm nhóm dữ liệu (\*)');
  lbl := TLabel.Create(Self);
  lbl.Parent := pnl;
  lbl.SetBounds(S(14), S(32), S(480), S(18));
  lbl.Font.Color := ClrMuted;
  lbl.Caption := IfThen(Multi, _('Giữ Ctrl / Shift để chọn nhiều. Tên hiển thị tự lấy theo tên thư mục.'),
    _('Bấm đúp để chọn. Tên hiển thị tự lấy theo tên thư mục (nếu chưa đặt).'));
  BtnCancel := TTfaButton.Create(Self);
  BtnCancel.Parent := pnl;
  BtnCancel.Kind := bkLight;
  BtnCancel.Caption := _('Huỷ');
  BtnCancel.OnClick := @CancelClick;
  BtnCancel.SetBounds(pnl.Width - S(110), S(54), S(96), S(34));
  BtnCancel.Anchors := [akRight, akBottom];
  BtnOk := TTfaButton.Create(Self);
  BtnOk.Parent := pnl;
  BtnOk.Kind := bkPrimary;
  BtnOk.Upper := True;
  BtnOk.Icon := 'folder-plus';
  BtnOk.Caption := _('Chọn');
  BtnOk.SetBounds(pnl.Width - S(244), S(54), S(126), S(34));
  BtnOk.Anchors := [akRight, akBottom];
  BtnOk.OnClick := @OkClick;

  Tree := TTreeView.Create(Self);
  Tree.Parent := Self;
  Tree.Align := alClient;
  Tree.BorderSpacing.Left := S(12);
  Tree.BorderSpacing.Right := S(12);
  Tree.ReadOnly := True;
  Tree.ShowRoot := True;
  Tree.RowSelect := True;
  Tree.DefaultItemHeight := S(24);
  Tree.Images := MakeImageList(Self, S(16));
  AddIconToList(Tree.Images, 'folder', 'G');
  AddIconToList(Tree.Images, 'folder-open', 'G');
  if Multi then
    Tree.Options := Tree.Options + [tvoAllowMultiselect];
  Tree.MultiSelectStyle := [msControlSelect, msShiftSelect, msSiblingOnly];
  Tree.OnExpanding := @TreeExpanding;
  Tree.OnDblClick := @TreeDblClick;
  FillRoot;
end;

procedure TFolderPickForm.AddKids(Node: TTreeNode; const Dir: string);
var
  sr: TSearchRec;
  names: TStringList;
  i: Integer;
  n: TTreeNode;
begin
  names := TStringList.Create;
  try
    names.Sorted := True;
    names.CaseSensitive := False;
    if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faDirectory or faHidden or faSysFile, sr) = 0 then
    try
      repeat
        if (sr.Attr and faDirectory <> 0) and (sr.Name <> '.') and (sr.Name <> '..') and
          (Pos(';' + LowerCase(sr.Name) + ';', SKIP_DIRS) = 0) and (sr.Attr and faSymLink = 0) then
          names.Add(sr.Name);
      until FindNext(sr) <> 0;
    finally
      FindClose(sr);
    end;
    for i := 0 to names.Count - 1 do
    begin
      n := Tree.Items.AddChild(Node, names[i]);
      n.ImageIndex := 0;
      n.SelectedIndex := 1;
      n.HasChildren := HasSubDir(IncludeTrailingPathDelimiter(Dir) + names[i]);
    end;
  finally
    names.Free;
  end;
end;

procedure TFolderPickForm.FillRoot;
begin
  LblRoot.Caption := IfThen(FRoot <> '', FRoot, _('(chưa chọn – bấm Đổi…)'));
  Tree.Items.BeginUpdate;
  try
    Tree.Items.Clear;
    if (FRoot <> '') and DirectoryExists(FRoot) then
      AddKids(nil, FRoot);
  finally
    Tree.Items.EndUpdate;
  end;
end;

function TFolderPickForm.NodeRel(Node: TTreeNode): string;
begin
  Result := '';
  while Node <> nil do
  begin
    if Result = '' then
      Result := Node.Text
    else
      Result := Node.Text + '\' + Result;
    Node := Node.Parent;
  end;
end;

procedure TFolderPickForm.TreeExpanding(Sender: TObject; Node: TTreeNode; var AllowExpansion: Boolean);
begin
  AllowExpansion := True;
  if Node.Count = 0 then
  begin
    Screen.Cursor := crHourGlass;
    try
      AddKids(Node, IncludeTrailingPathDelimiter(FRoot) + StringReplace(NodeRel(Node), '\', PathDelim, [rfReplaceAll]));
    finally
      Screen.Cursor := crDefault;
    end;
    if Node.Count = 0 then
      Node.HasChildren := False;
  end;
end;

procedure TFolderPickForm.TreeDblClick(Sender: TObject);
begin
  if (Tree.Selected <> nil) and not (tvoAllowMultiselect in Tree.Options) then
    OkClick(nil);
end;

procedure TFolderPickForm.RootClick(Sender: TObject);
var
  dlg: TSelectDirectoryDialog;
begin
  dlg := TSelectDirectoryDialog.Create(Self);
  try
    dlg.Title := _('Chọn thư mục gốc (thư mục được quét)');
    if FRoot <> '' then
      dlg.InitialDir := FRoot;
    if dlg.Execute then
    begin
      FRoot := ExcludeTrailingPathDelimiter(dlg.FileName);
      FillRoot;
    end;
  finally
    dlg.Free;
  end;
end;

procedure TFolderPickForm.OkClick(Sender: TObject);
begin
  if Tree.SelectionCount = 0 then
  begin
    MessageDlg(_('Chọn ít nhất một thư mục trong cây.'), mtInformation, [mbOK], 0);
    Exit;
  end;
  ModalResult := mrOk;
end;

procedure TFolderPickForm.CancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

function PickUnitFolders(AOwner: TComponent; var Root: string; Multi: Boolean; Paths: TStrings): Boolean;
var
  f: TFolderPickForm;
  i: Integer;
  rel: string;
begin
  Result := False;
  f := TFolderPickForm.CreateDlg(AOwner, Root, Multi);
  try
    if (f.FRoot = '') or not DirectoryExists(f.FRoot) then
      f.RootClick(nil);
    if f.ShowModal <> mrOk then
      Exit;
    for i := 0 to f.Tree.SelectionCount - 1 do
    begin
      rel := f.NodeRel(f.Tree.Selections[i]);
      if f.ChkKids.Checked then
        rel := rel + '\*';
      Paths.Add(rel);
    end;
    Root := f.FRoot;
    Result := Paths.Count > 0;
  finally
    f.Free;
  end;
end;

end.
