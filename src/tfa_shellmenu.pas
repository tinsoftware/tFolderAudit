{ tFolderAudit – menu chuột phải: mục riêng của tFolderAudit (có biểu tượng Lucide) ở trên,
  bên dưới là CHÍNH menu chuột phải của Windows Explorer cho file / thư mục đó (IContextMenu:
  Mở bằng, Gửi tới, 7-Zip, quét virus, Thuộc tính…). Shift + chuột phải hiện thêm lệnh mở rộng như Explorer. }
unit tfa_shellmenu;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types;

type
  TMenuSpec = record
    Id: Integer;        // > 0; 0 = đường kẻ ngăn; -1 = mở menu con (Caption, Icon); -2 = đóng menu con
    Caption: string;
    Icon: string;       // tên Lucide
    IconColor: Char;    // 'D' xám đậm, 'R' đỏ …
    Enabled: Boolean;
    Bold: Boolean;
  end;
  TMenuSpecArray = array of TMenuSpec;

  TShellMenuKind = (smNone, smCustom, smShell);
  TMenuPickEvent = procedure(Id: Integer) of object;

  TShellMenuResult = record
    Kind: TShellMenuKind;
    Id: Integer;
    Verb: string;       // động từ shell (delete, rename, properties, cut…) nếu lấy được
  end;

procedure AddSpec(var A: TMenuSpecArray; AId: Integer; const ACaption, AIcon: string; AColor: Char = 'D';
  AEnabled: Boolean = True; ABold: Boolean = False);
procedure AddSep(var A: TMenuSpecArray);
procedure AddSubBegin(var A: TMenuSpecArray; const ACaption, AIcon: string; AColor: Char = 'D');
procedure AddSubEnd(var A: TMenuSpecArray);

{ Hiện menu tại điểm màn hình Pt. WithShell = thêm menu Windows. Trả về lựa chọn. }
function ShowItemMenu(OwnerWnd: THandle; Paths: TStrings; const Pt: TPoint; const Items: TMenuSpecArray;
  WithShell, Extended: Boolean; AsyncPick: TMenuPickEvent): TShellMenuResult;

implementation

{$IFDEF WINDOWS}
uses
  Windows, ActiveX, ShlObj, ComObj, Graphics, IntfGraphics, FPImage, tfa_ui;
{$ELSE}
uses
  Menus, tfa_ui;
{$ENDIF}

procedure AddSpec(var A: TMenuSpecArray; AId: Integer; const ACaption, AIcon: string; AColor: Char;
  AEnabled: Boolean; ABold: Boolean);
var
  n: Integer;
begin
  n := Length(A);
  SetLength(A, n + 1);
  A[n].Id := AId;
  A[n].Caption := ACaption;
  A[n].Icon := AIcon;
  A[n].IconColor := AColor;
  A[n].Enabled := AEnabled;
  A[n].Bold := ABold;
end;

procedure AddSep(var A: TMenuSpecArray);
begin
  AddSpec(A, 0, '', '');
end;

procedure AddSubBegin(var A: TMenuSpecArray; const ACaption, AIcon: string; AColor: Char);
begin
  AddSpec(A, -1, ACaption, AIcon, AColor);
end;

procedure AddSubEnd(var A: TMenuSpecArray);
begin
  AddSpec(A, -2, '', '');
end;

{$IFDEF WINDOWS}

const
  ShellFirst = 1000;
  ShellLast = $7FFF;
  GCS_VERBW_ = 4;
  CMIC_MASK_UNICODE_ = $00004000;
  CMIC_MASK_PTINVOKE_ = $20000000;
  CMIC_MASK_SHIFT_DOWN_ = $10000000;
  CMIC_MASK_CONTROL_DOWN_ = $40000000;
  MIIM_BITMAP_ = $00000080;

type
  TCMInvokeCommandInfoExW = record
    cbSize: DWORD;
    fMask: DWORD;
    hwnd: HWND;
    lpVerb: LPCSTR;
    lpParameters: LPCSTR;
    lpDirectory: LPCSTR;
    nShow: Integer;
    dwHotKey: DWORD;
    hIcon: THandle;
    lpTitle: LPCSTR;
    lpVerbW: LPCWSTR;
    lpParametersW: LPCWSTR;
    lpDirectoryW: LPCWSTR;
    lpTitleW: LPCWSTR;
    ptInvoke: TPoint;
  end;

  TMenuItemInfoW2 = record
    cbSize, fMask, fType, fState, wID: UINT;
    hSubMenu: HMENU;
    hbmpChecked, hbmpUnchecked: HBITMAP;
    dwItemData: ULONG_PTR;
    dwTypeData: LPWSTR;
    cch: UINT;
    hbmpItem: HBITMAP;
  end;

function XSHParseDisplayName(pszName: PWideChar; pbc: Pointer; out ppidl: PItemIDList; sfgaoIn: ULONG;
  psfgaoOut: PULONG): HRESULT; stdcall; external 'shell32' name 'SHParseDisplayName';
function XSHBindToParent(pidl: PItemIDList; const riid: TGUID; out ppv; out ppidlLast: PItemIDList): HRESULT;
  stdcall; external 'shell32' name 'SHBindToParent';
function XSetMenuItemInfoW(hMenu: HMENU; uItem: UINT; fByPosition: BOOL; const lpmii: TMenuItemInfoW2): BOOL;
  stdcall; external 'user32' name 'SetMenuItemInfoW';

var
  GCM2: IContextMenu2 = nil;
  GCM3: IContextMenu3 = nil;
  GOldProc: LONG_PTR = 0;
  GBitmaps: TStringList = nil;

function MenuWndProc(Wnd: HWND; Msg: UINT; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;
var
  res: LRESULT;
begin
  case Msg of
    WM_INITMENUPOPUP, WM_DRAWITEM, WM_MEASUREITEM, WM_MENUCHAR, WM_MENUSELECT:
      begin
        if GCM3 <> nil then
        begin
          res := 0;
          if Succeeded(GCM3.HandleMenuMsg2(Msg, wParam, lParam, @res)) then
            Exit(res);
        end
        else if GCM2 <> nil then
        begin
          if Succeeded(GCM2.HandleMenuMsg(Msg, wParam, lParam)) then
            Exit(0);
        end;
      end;
  end;
  Result := CallWindowProcW(WNDPROC(GOldProc), Wnd, Msg, wParam, lParam);
end;

{ PNG Lucide → HBITMAP 32 bit (alpha nhân sẵn) cho menu Win32 }
function IconBitmap(const Name: string; C: Char): HBITMAP;
var
  key: string;
  i, x, y, px: Integer;
  png: TPortableNetworkGraphic;
  img: TLazIntfImage;
  bi: TBitmapInfo;
  bits: PLongWord;
  col: TFPColor;
  a, r, g, b: LongWord;
  dc: HDC;
begin
  Result := 0;
  if Name = '' then
    Exit;
  key := Name + '_' + C;
  if GBitmaps = nil then
    GBitmaps := TStringList.Create;
  i := GBitmaps.IndexOf(key);
  if i >= 0 then
    Exit(HBITMAP(PtrUInt(GBitmaps.Objects[i])));
  px := GetSystemMetrics(SM_CXSMICON);
  png := LoadIcon(Name, C, px);
  if png = nil then
    Exit;
  img := png.CreateIntfImage;
  try
    FillChar(bi, SizeOf(bi), 0);
    bi.bmiHeader.biSize := SizeOf(bi.bmiHeader);
    bi.bmiHeader.biWidth := px;
    bi.bmiHeader.biHeight := -px; // từ trên xuống
    bi.bmiHeader.biPlanes := 1;
    bi.bmiHeader.biBitCount := 32;
    bi.bmiHeader.biCompression := BI_RGB;
    dc := GetDC(0);
    bits := nil;
    Result := CreateDIBSection(dc, bi, DIB_RGB_COLORS, Pointer(bits), 0, 0);
    ReleaseDC(0, dc);
    if (Result = 0) or (bits = nil) then
      Exit(0);
    for y := 0 to px - 1 do
      for x := 0 to px - 1 do
      begin
        if (img.Width = px) then
          col := img.Colors[x, y]
        else
          col := img.Colors[x * img.Width div px, y * img.Height div px];
        a := col.Alpha shr 8;
        r := (col.Red shr 8) * a div 255;
        g := (col.Green shr 8) * a div 255;
        b := (col.Blue shr 8) * a div 255;
        PLongWord(PByte(bits) + (y * px + x) * 4)^ := (a shl 24) or (r shl 16) or (g shl 8) or b;
      end;
  finally
    img.Free;
  end;
  GBitmaps.AddObject(key, TObject(PtrUInt(Result)));
end;

function ShowItemMenu(OwnerWnd: THandle; Paths: TStrings; const Pt: TPoint; const Items: TMenuSpecArray;
  WithShell, Extended: Boolean; AsyncPick: TMenuPickEvent): TShellMenuResult;
var
  menu, cur, sub: HMENU;
  stack: array of HMENU;
  i, n, cmd: Integer;
  pidls: array of PItemIDList;
  childs: array of PItemIDList;
  folder: IShellFolder;
  cm: IContextMenu;
  parentDir: string;
  last: PItemIDList;
  ws: UnicodeString;
  mii: TMenuItemInfoW2;
  flags: UINT;
  ci: TCMInvokeCommandInfoExW;
  verb: array[0..127] of WideChar;
  hr: HRESULT;
begin
  Result.Kind := smNone;
  Result.Id := 0;
  Result.Verb := '';
  menu := CreatePopupMenu;
  if menu = 0 then
    Exit;
  cm := nil;
  pidls := nil;
  try
    // --- mục riêng của tFolderAudit (có thể lồng menu con) ---
    SetLength(stack, 1);
    stack[0] := menu;
    for i := 0 to High(Items) do
    begin
      cur := stack[High(stack)];
      case Items[i].Id of
        0: AppendMenuW(cur, MF_SEPARATOR, 0, nil);
        -1:
          begin
            sub := CreatePopupMenu;
            ws := UnicodeString(Items[i].Caption);
            AppendMenuW(cur, MF_STRING or MF_POPUP, UINT_PTR(sub), PWideChar(ws));
            FillChar(mii, SizeOf(mii), 0);
            mii.cbSize := SizeOf(mii);
            mii.fMask := MIIM_BITMAP_;
            mii.hbmpItem := IconBitmap(Items[i].Icon, Items[i].IconColor);
            if mii.hbmpItem <> 0 then
              XSetMenuItemInfoW(cur, GetMenuItemCount(cur) - 1, True, mii);
            SetLength(stack, Length(stack) + 1);
            stack[High(stack)] := sub;
          end;
        -2:
          if Length(stack) > 1 then
            SetLength(stack, Length(stack) - 1);
      else
        ws := UnicodeString(Items[i].Caption);
        flags := MF_STRING;
        if not Items[i].Enabled then
          flags := flags or MF_GRAYED;
        AppendMenuW(cur, flags, Items[i].Id, PWideChar(ws));
        FillChar(mii, SizeOf(mii), 0);
        mii.cbSize := SizeOf(mii);
        mii.fMask := MIIM_BITMAP_;
        mii.hbmpItem := IconBitmap(Items[i].Icon, Items[i].IconColor);
        if mii.hbmpItem <> 0 then
          XSetMenuItemInfoW(cur, Items[i].Id, False, mii);
        if Items[i].Bold then
          SetMenuDefaultItem(cur, Items[i].Id, 0);
      end;
    end;

    // --- menu của Windows Explorer ---
    if WithShell and (Paths <> nil) and (Paths.Count > 0) then
    begin
      parentDir := ExtractFileDir(ExcludeTrailingPathDelimiter(Paths[0]));
      n := 0;
      SetLength(pidls, Paths.Count);
      SetLength(childs, Paths.Count);
      for i := 0 to Paths.Count - 1 do
      begin
        // chỉ gộp các mục cùng thư mục cha (giống Explorer)
        if (i > 0) and not SameText(ExtractFileDir(ExcludeTrailingPathDelimiter(Paths[i])), parentDir) then
          Continue;
        ws := UnicodeString(ExcludeTrailingPathDelimiter(Paths[i]));
        if (Length(ws) = 2) and (ws[2] = ':') then
          ws := ws + '\';
        if Succeeded(XSHParseDisplayName(PWideChar(ws), nil, pidls[n], 0, nil)) then
          Inc(n);
      end;
      if n > 0 then
      begin
        hr := XSHBindToParent(pidls[0], IID_IShellFolder, folder, last);
        if Succeeded(hr) and (folder <> nil) then
        begin
          for i := 0 to n - 1 do
            childs[i] := ILFindLastID(pidls[i]);
          if Succeeded(folder.GetUIObjectOf(OwnerWnd, n, childs[0], IID_IContextMenu, nil, cm)) and (cm <> nil) then
          begin
            if GetMenuItemCount(menu) > 0 then
              AppendMenuW(menu, MF_SEPARATOR, 0, nil);
            flags := CMF_NORMAL or CMF_EXPLORE;
            if Extended then
              flags := flags or CMF_EXTENDEDVERBS;
            if Failed(cm.QueryContextMenu(menu, GetMenuItemCount(menu), ShellFirst, ShellLast, flags)) then
              cm := nil
            else
            begin
              cm.QueryInterface(IID_IContextMenu3, GCM3);
              if GCM3 = nil then
                cm.QueryInterface(IID_IContextMenu2, GCM2);
            end;
          end;
        end;
      end;
    end;

    // --- hiện menu; chuyển tiếp thông điệp vẽ menu con (Gửi tới, Mở bằng…) cho shell ---
    GOldProc := SetWindowLongPtrW(OwnerWnd, GWLP_WNDPROC, LONG_PTR(@MenuWndProc));
    try
      SetForegroundWindow(OwnerWnd);
      cmd := Integer(TrackPopupMenuEx(menu, TPM_RETURNCMD or TPM_RIGHTBUTTON or TPM_LEFTALIGN, Pt.X, Pt.Y,
        OwnerWnd, nil));
      PostMessage(OwnerWnd, WM_NULL, 0, 0);
    finally
      SetWindowLongPtrW(OwnerWnd, GWLP_WNDPROC, GOldProc);
      GOldProc := 0;
    end;

    if cmd <= 0 then
      Exit;
    if cmd < ShellFirst then
    begin
      Result.Kind := smCustom;
      Result.Id := cmd;
      Exit;
    end;
    if cm = nil then
      Exit;
    // động từ của lệnh shell (để biết có phải "delete" / "rename" không)
    FillChar(verb, SizeOf(verb), 0);
    if Succeeded(cm.GetCommandString(cmd - ShellFirst, GCS_VERBW_, nil, PChar(@verb[0]), Length(verb))) then
      Result.Verb := LowerCase(string(UnicodeString(PWideChar(@verb[0]))));
    FillChar(ci, SizeOf(ci), 0);
    ci.cbSize := SizeOf(ci);
    ci.fMask := CMIC_MASK_UNICODE_ or CMIC_MASK_PTINVOKE_;
    if GetKeyState(VK_SHIFT) < 0 then
      ci.fMask := ci.fMask or CMIC_MASK_SHIFT_DOWN_;
    if GetKeyState(VK_CONTROL) < 0 then
      ci.fMask := ci.fMask or CMIC_MASK_CONTROL_DOWN_;
    ci.hwnd := OwnerWnd;
    ci.lpVerb := LPCSTR(PtrUInt(cmd - ShellFirst));
    ci.lpVerbW := LPCWSTR(PtrUInt(cmd - ShellFirst));
    ci.nShow := SW_SHOWNORMAL;
    ci.ptInvoke := Pt;
    cm.InvokeCommand(PCMInvokeCommandInfo(@ci)^);
    Result.Kind := smShell;
    Result.Id := cmd;
  finally
    GCM3 := nil;
    GCM2 := nil;
    cm := nil;
    folder := nil;
    for i := 0 to High(pidls) do
      if pidls[i] <> nil then
        CoTaskMemFree(pidls[i]);
    DestroyMenu(menu);
  end;
end;

initialization
  OleInitialize(nil);

finalization
  if GBitmaps <> nil then
  begin
    while GBitmaps.Count > 0 do
    begin
      DeleteObject(HBITMAP(PtrUInt(GBitmaps.Objects[0])));
      GBitmaps.Delete(0);
    end;
    GBitmaps.Free;
  end;
  OleUninitialize;

{$ELSE}

type
  TMenuCatcher = class
    OnPick: TMenuPickEvent;
    procedure Click(Sender: TObject);
  end;

var
  GPopup: TPopupMenu = nil;
  GCatcher: TMenuCatcher = nil;

procedure TMenuCatcher.Click(Sender: TObject);
begin
  if Assigned(OnPick) then
    OnPick(TMenuItem(Sender).Tag);
end;

{ macOS / Linux: menu LCL (không đồng bộ) – lựa chọn trả qua AsyncPick }
function ShowItemMenu(OwnerWnd: THandle; Paths: TStrings; const Pt: TPoint; const Items: TMenuSpecArray;
  WithShell, Extended: Boolean; AsyncPick: TMenuPickEvent): TShellMenuResult;
var
  mi: TMenuItem;
  stack: array of TMenuItem;
  i: Integer;
begin
  Result.Kind := smNone;
  Result.Id := 0;
  Result.Verb := '';
  FreeAndNil(GPopup);
  if GCatcher = nil then
    GCatcher := TMenuCatcher.Create;
  GCatcher.OnPick := AsyncPick;
  GPopup := TPopupMenu.Create(nil);
  SetLength(stack, 1);
  stack[0] := GPopup.Items;
  for i := 0 to High(Items) do
  begin
    if Items[i].Id = -2 then
    begin
      if Length(stack) > 1 then
        SetLength(stack, Length(stack) - 1);
      Continue;
    end;
    mi := TMenuItem.Create(GPopup);
    if Items[i].Id = 0 then
      mi.Caption := '-'
    else if Items[i].Id = -1 then
      mi.Caption := Items[i].Caption
    else
    begin
      mi.Caption := Items[i].Caption;
      mi.Tag := Items[i].Id;
      mi.Enabled := Items[i].Enabled;
      mi.Default := Items[i].Bold;
      mi.OnClick := @GCatcher.Click;
    end;
    stack[High(stack)].Add(mi);
    if Items[i].Id = -1 then
    begin
      SetLength(stack, Length(stack) + 1);
      stack[High(stack)] := mi;
    end;
  end;
  GPopup.PopUp(Pt.X, Pt.Y);
end;

finalization
  GPopup.Free;
  GCatcher.Free;

{$ENDIF}

end.
