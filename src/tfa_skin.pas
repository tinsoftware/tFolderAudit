(* tFolderAudit – "khoác áo" cho ô nhập & ô chọn của Windows cho đồng bộ với nút TTfaButton / giao diện web:
  nền trắng, viền mảnh xám bo góc, di chuột viền đậm hơn, đang nhập viền xanh (màu chính), mũi tên chevron mảnh,
  chữ canh giữa theo chiều dọc. KHÔNG đổi vị trí / kích thước điều khiển – chỉ vẽ lại phần khung:
  • TEdit / TMemo / TSpinEdit: WM_NCCALCSIZE (thêm lề trong) + WM_NCPAINT (vẽ khung bo góc); nút tăng giảm của
    TSpinEdit (cửa sổ msctls_updown32 riêng) vẽ lại thành hai chevron.
  • TComboBox: tự vẽ WM_PAINT (khung, chữ mục đang chọn, chevron); kiểu gõ được (csDropDown) giữ ô nhập bên trong.
  Áp tự động cho mọi cửa sổ đang hiện (quét lúc rảnh – SkinInit), bỏ qua ô không viền (ô sửa tại chỗ trong lưới, cây).
  Linux / macOS: không làm gì (giao diện của hệ thống). *)
unit tfa_skin;

{$mode objfpc}{$H+}

interface

procedure SkinInit;

implementation

{$IFDEF WINDOWS}
uses
  Windows, Classes, SysUtils, Controls, StdCtrls, Forms, Graphics, ComCtrls, Grids, Spin, Math, tfa_ui;

const
  PROP_SKIN = 'tfaSkin';
  PROP_HOT = 'tfaHot';
  K_EDIT = 1;
  K_COMBO = 2;
  K_UPDOWN = 3;
  K_TAB = 4;
  K_CHECK = 5;
  PROP_HOTTAB = 'tfaHotTab';
  TCM_GETIMAGELIST_ = $1302;
  TCM_GETITEMCOUNT_ = $1304;
  TCM_GETITEMRECT_ = $130A;
  TCM_GETCURSEL_ = $130B;
  TCM_HITTEST_ = $130D;
  TCM_GETITEMW_ = $133C;
  TCIF_TEXT_ = 1;
  TCIF_IMAGE_ = 2;
  TCS_BOTTOM_ = 2;
  TCS_VERTICAL_ = $80;
  BS_PUSHLIKE_ = $1000;
  BM_SETSTATE_ = $00F3;
  BM_SETCHECK_ = $00F1;
  WM_UPDATEUISTATE_ = $0128;
  WM_MOUSELEAVE_ = $02A3;
  CB_GETDROPPEDSTATE_ = $0157;
  UDM_GETBUDDY_ = WM_USER + 106;

type
  SUBCLASSPROC = function(h: HWND; uMsg: UINT; wP: WPARAM; lP: LPARAM; uId: UINT_PTR; dwRef: DWORD_PTR): LRESULT; stdcall;

function SetWindowSubclass(h: HWND; pfn: SUBCLASSPROC; uId: UINT_PTR; dwRef: DWORD_PTR): BOOL; stdcall;
  external 'comctl32.dll' name 'SetWindowSubclass';
function RemoveWindowSubclass(h: HWND; pfn: SUBCLASSPROC; uId: UINT_PTR): BOOL; stdcall;
  external 'comctl32.dll' name 'RemoveWindowSubclass';
function DefSubclassProc(h: HWND; uMsg: UINT; wP: WPARAM; lP: LPARAM): LRESULT; stdcall;
  external 'comctl32.dll' name 'DefSubclassProc';
function ImageList_Draw(himl: THandle; i: Integer; hdcDst: HDC; x, y: Integer; fStyle: UINT): BOOL; stdcall;
  external 'comctl32.dll' name 'ImageList_Draw';
function ImageList_GetIconSize(himl: THandle; var cx, cy: Integer): BOOL; stdcall;
  external 'comctl32.dll' name 'ImageList_GetIconSize';

type
  TTCItemW = record
    mask, dwState, dwStateMask: UINT;
    pszText: PWideChar;
    cchTextMax, iImage: Integer;
    lParam: LPARAM;
  end;
  TTCHitTest = record
    pt: TPoint;
    flags: UINT;
  end;

type
  TWinAccess = class(TWinControl);

  TSkinIdle = class
    procedure Idle(Sender: TObject; var Done: Boolean);
  end;

var
  GIdle: TSkinIdle = nil;
  GLastScan: QWord = 0;
  GLastFocus: HWND = 0;

{ ---------- màu & vẽ ---------- }

function Rgb(C: TColor): COLORREF;
begin
  Result := ColorToRGB(C);
end;

function ParentBg(h: HWND): COLORREF;
var
  c: TWinControl;
  p: HWND;
begin
  p := GetParent(h);
  c := FindControl(p);
  if c <> nil then
    Result := Rgb(c.GetRGBColorResolvingParent)
  else
    Result := GetSysColor(COLOR_BTNFACE);
end;

function IsHot(h: HWND): Boolean;
begin
  Result := GetProp(h, PROP_HOT) <> 0;
end;

function HasFocusIn(h: HWND): Boolean;
var
  f: HWND;
begin
  f := GetFocus;
  Result := (f <> 0) and ((f = h) or IsChild(h, f));
end;

{ khung bo góc: R = khung trong toạ độ DC (có thể tràn ra ngoài vùng vẽ – dùng cho nút tăng giảm) }
procedure DrawFrame(dc: HDC; const R: TRect; Focused, Hot, Enabled: Boolean);
var
  pen, oldPen: HPEN;
  br, oldBr: HBRUSH;
  rad: Integer;
  clr: COLORREF;
begin
  rad := S(10);
  if not Enabled then
    clr := Rgb(ClrLine)
  else if Focused then
    clr := Rgb(ClrPrimary)
  else if Hot then
    clr := Rgb($B8A394)          // #94A3B8
  else
    clr := Rgb($E1D5CB);         // #CBD5E1
  pen := CreatePen(PS_SOLID, 1, clr);
  if Enabled then
    br := CreateSolidBrush(Rgb(clWhite))
  else
    br := CreateSolidBrush(Rgb(ClrSoft));
  oldPen := SelectObject(dc, pen);
  oldBr := SelectObject(dc, br);
  RoundRect(dc, R.Left, R.Top, R.Right, R.Bottom, rad, rad);
  if Focused and Enabled then
  begin
    // viền xanh dày 2 px: thêm một vòng bên trong
    SelectObject(dc, GetStockObject(NULL_BRUSH));
    RoundRect(dc, R.Left + 1, R.Top + 1, R.Right - 1, R.Bottom - 1, rad - 2, rad - 2);
  end;
  SelectObject(dc, oldPen);
  SelectObject(dc, oldBr);
  DeleteObject(pen);
  DeleteObject(br);
end;

procedure FillBg(dc: HDC; const R: TRect; C: COLORREF);
var
  br: HBRUSH;
begin
  br := CreateSolidBrush(C);
  FillRect(dc, R, br);
  DeleteObject(br);
end;

{ chevron mảnh (2 px), tâm (Cx, Cy), nửa bề ngang W }
procedure DrawChevron(dc: HDC; Cx, Cy, W: Integer; Up: Boolean; C: COLORREF);
var
  pen, oldPen: HPEN;
  lb: LOGBRUSH;
  pts: array[0..2] of TPoint;
  hh: Integer;
begin
  hh := Max(2, W div 2);
  if Up then
  begin
    pts[0] := Point(Cx - W, Cy + hh);
    pts[1] := Point(Cx, Cy - hh);
    pts[2] := Point(Cx + W, Cy + hh);
  end
  else
  begin
    pts[0] := Point(Cx - W, Cy - hh);
    pts[1] := Point(Cx, Cy + hh);
    pts[2] := Point(Cx + W, Cy - hh);
  end;
  lb.lbStyle := BS_SOLID;
  lb.lbColor := C;
  lb.lbHatch := 0;
  pen := ExtCreatePen(PS_GEOMETRIC or PS_SOLID or PS_ENDCAP_ROUND or PS_JOIN_ROUND, Max(2, S(2) - 1), lb, 0, nil);
  oldPen := SelectObject(dc, pen);
  Polyline(dc, pts, 3);
  SelectObject(dc, oldPen);
  DeleteObject(pen);
end;

function ChevronColor(Focused, Enabled: Boolean): COLORREF;
begin
  if not Enabled then
    Result := Rgb(ClrLine)
  else if Focused then
    Result := Rgb(ClrPrimary)
  else
    Result := Rgb($8B7464);       // #64748B
end;

type
  TUdFind = record
    Edit: HWND;
    Ctl: Pointer;
    Found: HWND;
  end;
  PUdFind = ^TUdFind;

function UdEnum(h: HWND; lp: LPARAM): BOOL; stdcall;
var
  f: PUdFind;
  cls: array[0..63] of WideChar;
begin
  Result := True;
  f := PUdFind(lp);
  GetClassNameW(h, @cls[0], 64);
  if WideString(PWideChar(@cls[0])) <> 'msctls_updown32' then
    Exit;
  // LCL gắn nút với ô nhập bằng UDM_SETBUDDY và thuộc tính "WinControl" (tuỳ phiên bản Lazarus)
  if (HWND(SendMessage(h, UDM_GETBUDDY_, 0, 0)) = f^.Edit) or
    ((f^.Ctl <> nil) and (Pointer(GetProp(h, 'WinControl')) = f^.Ctl)) then
  begin
    f^.Found := h;
    Result := False;
  end;
end;

{ nút tăng giảm của TSpinEdit: cửa sổ anh em (hoặc con) của ô nhập }
function UpDownOf(Edit: HWND): HWND;
var
  f: TUdFind;
begin
  f.Edit := Edit;
  f.Ctl := FindControl(Edit);
  f.Found := 0;
  EnumChildWindows(GetAncestor(Edit, GA_ROOT), @UdEnum, LPARAM(@f));
  Result := f.Found;
end;

{ khung chung của ô số = ô nhập ∪ nút tăng giảm (Lazarus 4: nút nằm cạnh ô; Lazarus 3: nút nằm trong ô),
  trả về theo toạ độ cửa sổ W }
function SpinFrame(Edit, Ud, W: HWND): TRect;
var
  er, ur, wr: TRect;
begin
  GetWindowRect(Edit, er);
  if Ud <> 0 then
  begin
    GetWindowRect(Ud, ur);
    UnionRect(er, er, ur);
  end;
  GetWindowRect(W, wr);
  Result := er;
  OffsetRect(Result, -wr.Left, -wr.Top);
end;

procedure TrackLeave(h: HWND);
var
  t: TTrackMouseEvent;
begin
  if IsHot(h) then
    Exit;
  SetProp(h, PROP_HOT, 1);
  t.cbSize := SizeOf(t);
  t.dwFlags := TME_LEAVE;
  t.hwndTrack := h;
  t.dwHoverTime := 0;
  TrackMouseEvent(t);
end;

procedure RedrawSkin(h: HWND);
var
  k: PtrUInt;
  u: HWND;
begin
  k := PtrUInt(GetProp(h, PROP_SKIN));
  if k = K_EDIT then
  begin
    RedrawWindow(h, nil, 0, RDW_FRAME or RDW_INVALIDATE);
    u := UpDownOf(h);
    if u <> 0 then
      InvalidateRect(u, nil, False);
  end
  else if k <> 0 then
    InvalidateRect(h, nil, False);
end;

{ ---------- ô nhập ---------- }

function EditProc(h: HWND; uMsg: UINT; wP: WPARAM; lP: LPARAM): LRESULT;
var
  p: PNCCalcSizeParams;
  r, wr, cr: TRect;
  dc: HDC;
  f: HFONT;
  tm: TTextMetric;
  ex, ey, ch, rightExtra, winRight: Integer;
  multi, scroll: Boolean;
  u: HWND;
  pt: TPoint;
begin
  multi := (GetWindowLong(h, GWL_STYLE) and ES_MULTILINE) <> 0;
  case uMsg of
    WM_NCCALCSIZE:
      begin
        winRight := 0;
        if wP <> 0 then
          winRight := PNCCalcSizeParams(lP)^.rgrc[0].Right;   // mép phải cửa sổ (toạ độ cửa sổ cha)
        Result := DefSubclassProc(h, uMsg, wP, lP);
        if wP = 0 then
          Exit;
        p := PNCCalcSizeParams(lP);
        r := p^.rgrc[0];
        ex := Max(0, S(9) - 2);
        rightExtra := 0;
        u := UpDownOf(h);
        if u <> 0 then
        begin
          // chỉ chừa phần nút nằm đè lên ô nhập
          GetWindowRect(u, wr);
          MapWindowPoints(0, GetParent(h), wr, 2);
          rightExtra := Max(0, winRight - wr.Left - 2);
        end;
        if multi then
          ey := S(3)
        else
        begin
          dc := GetDC(h);
          f := HFONT(SendMessage(h, WM_GETFONT, 0, 0));
          if f <> 0 then
            SelectObject(dc, f);
          GetTextMetrics(dc, tm);
          ReleaseDC(h, dc);
          ch := r.Bottom - r.Top;
          ey := Max(0, (ch - tm.tmHeight) div 2);
        end;
        Inc(r.Left, ex);
        Dec(r.Right, ex + rightExtra);
        Inc(r.Top, ey);
        Dec(r.Bottom, ey);
        if r.Right < r.Left then
          r.Right := r.Left;
        if r.Bottom < r.Top then
          r.Bottom := r.Top;
        p^.rgrc[0] := r;
      end;
    WM_NCPAINT:
      begin
        scroll := (GetWindowLong(h, GWL_STYLE) and (WS_VSCROLL or WS_HSCROLL)) <> 0;
        if scroll then
          DefSubclassProc(h, uMsg, wP, lP);   // thanh cuộn của TMemo
        GetWindowRect(h, wr);
        GetClientRect(h, cr);
        pt := Point(0, 0);
        ClientToScreen(h, pt);
        OffsetRect(cr, pt.X - wr.Left, pt.Y - wr.Top);
        OffsetRect(wr, -wr.Left, -wr.Top);
        dc := GetWindowDC(h);
        try
          ExcludeClipRect(dc, cr.Left, cr.Top, cr.Right, cr.Bottom);
          if scroll then
          begin
            // chừa thanh cuộn (nằm sát mép phải / dưới vùng nhập)
            if (GetWindowLong(h, GWL_STYLE) and WS_VSCROLL) <> 0 then
              ExcludeClipRect(dc, cr.Right, cr.Top, cr.Right + GetSystemMetrics(SM_CXVSCROLL), cr.Bottom);
            if (GetWindowLong(h, GWL_STYLE) and WS_HSCROLL) <> 0 then
              ExcludeClipRect(dc, cr.Left, cr.Bottom, cr.Right, cr.Bottom + GetSystemMetrics(SM_CYHSCROLL));
          end;
          FillBg(dc, wr, ParentBg(h));
          u := UpDownOf(h);
          if u <> 0 then
            DrawFrame(dc, SpinFrame(h, u, h), HasFocusIn(h), IsHot(h) or IsHot(u), IsWindowEnabled(h))
          else
            DrawFrame(dc, wr, HasFocusIn(h), IsHot(h), IsWindowEnabled(h));
        finally
          ReleaseDC(h, dc);
        end;
        Result := 0;
      end;
    WM_SETFOCUS, WM_KILLFOCUS, WM_ENABLE:
      begin
        Result := DefSubclassProc(h, uMsg, wP, lP);
        RedrawSkin(h);
      end;
    WM_MOUSEMOVE:
      begin
        if not IsHot(h) then
        begin
          TrackLeave(h);
          RedrawSkin(h);
        end;
        Result := DefSubclassProc(h, uMsg, wP, lP);
      end;
    WM_MOUSELEAVE_:
      begin
        RemoveProp(h, PROP_HOT);
        RedrawSkin(h);
        Result := DefSubclassProc(h, uMsg, wP, lP);
      end;
  else
    Result := DefSubclassProc(h, uMsg, wP, lP);
  end;
end;

{ ---------- nút tăng giảm của TSpinEdit ---------- }

procedure FitUpDown(h: HWND; wp: PWindowPos);
var
  ed: HWND;
  er: TRect;
begin
  if (wp^.flags and SWP_NOSIZE <> 0) and (wp^.flags and SWP_NOMOVE <> 0) then
    Exit;
  ed := HWND(SendMessage(h, UDM_GETBUDDY_, 0, 0));
  if ed = 0 then
    Exit;
  GetWindowRect(ed, er);
  MapWindowPoints(0, GetParent(h), er, 2);
  if wp^.flags and SWP_NOMOVE = 0 then
    wp^.y := er.Top
  else
    Exit;
  if wp^.flags and SWP_NOSIZE = 0 then
    wp^.cy := er.Bottom - er.Top;
end;

function UpDownProc(h: HWND; uMsg: UINT; wP: WPARAM; lP: LPARAM): LRESULT;
var
  ps: TPaintStruct;
  dc: HDC;
  cr, er, ur, fr: TRect;
  ed: HWND;
  pt: TPoint;
  hotUp, hotDn, foc, en: Boolean;
  cx, half: Integer;
begin
  case uMsg of
    WM_PAINT:
      begin
        dc := BeginPaint(h, ps);
        try
          GetClientRect(h, cr);
          ed := HWND(SendMessage(h, UDM_GETBUDDY_, 0, 0));
          en := IsWindowEnabled(h);
          foc := (ed <> 0) and HasFocusIn(ed);
          FillBg(dc, cr, ParentBg(h));
          // vẽ lại đúng phần khung của ô nhập nằm dưới nút (để góc bo khớp)
          if ed <> 0 then
          begin
            fr := SpinFrame(ed, h, h);
            DrawFrame(dc, fr, foc, IsHot(ed) or IsHot(h), en);
          end
          else
            fr := cr;
          GetCursorPos(pt);
          ScreenToClient(h, pt);
          half := (cr.Bottom - cr.Top) div 2;
          hotUp := IsHot(h) and PtInRect(cr, pt) and (pt.Y < half);
          hotDn := IsHot(h) and PtInRect(cr, pt) and (pt.Y >= half);
          if hotUp then
            FillBg(dc, Rect(cr.Left + 2, cr.Top + 2, cr.Right - S(3), half), Rgb(ClrSoft));
          if hotDn then
            FillBg(dc, Rect(cr.Left + 2, half, cr.Right - S(3), cr.Bottom - 2), Rgb(ClrSoft));
          cx := Min((cr.Left + cr.Right) div 2, fr.Right - S(10));
          DrawChevron(dc, cx, half div 2 + 1, S(3), True, ChevronColor(foc or hotUp, en));
          DrawChevron(dc, cx, half + (cr.Bottom - half) div 2 - 1, S(3), False, ChevronColor(foc or hotDn, en));
        finally
          EndPaint(h, ps);
        end;
        Result := 0;
      end;
    WM_ERASEBKGND:
      Result := 1;
    WM_WINDOWPOSCHANGING:
      begin
        // nút cao bằng cả ô số (Lazarus đặt nút thấp hơn 1 px trên / dưới → khung bị hở)
        FitUpDown(h, PWindowPos(lP));
        Result := DefSubclassProc(h, uMsg, wP, lP);
      end;
    WM_MOUSEMOVE:
      begin
        TrackLeave(h);
        InvalidateRect(h, nil, False);
        Result := DefSubclassProc(h, uMsg, wP, lP);
      end;
    WM_MOUSELEAVE_:
      begin
        RemoveProp(h, PROP_HOT);
        InvalidateRect(h, nil, False);
        Result := DefSubclassProc(h, uMsg, wP, lP);
      end;
    WM_LBUTTONDOWN, WM_LBUTTONUP:
      begin
        Result := DefSubclassProc(h, uMsg, wP, lP);
        InvalidateRect(h, nil, False);
      end;
  else
    Result := DefSubclassProc(h, uMsg, wP, lP);
  end;
end;

procedure FitUpDownNow(h: HWND);
var
  ed: HWND;
  er, ur: TRect;
begin
  ed := HWND(SendMessage(h, UDM_GETBUDDY_, 0, 0));
  if ed = 0 then
    Exit;
  GetWindowRect(ed, er);
  GetWindowRect(h, ur);
  MapWindowPoints(0, GetParent(h), er, 2);
  MapWindowPoints(0, GetParent(h), ur, 2);
  SetWindowPos(h, 0, ur.Left, er.Top, ur.Right - ur.Left, er.Bottom - er.Top, SWP_NOZORDER or SWP_NOACTIVATE);
  InvalidateRect(h, nil, True);
  RedrawWindow(ed, nil, 0, RDW_FRAME or RDW_INVALIDATE);
end;

{ ---------- ô chọn ---------- }

function ComboProc(h: HWND; uMsg: UINT; wP: WPARAM; lP: LPARAM): LRESULT;
var
  ps: TPaintStruct;
  dc: HDC;
  cr, tr: TRect;
  en, foc, dropped, editable: Boolean;
  buf: array[0..1023] of WideChar;
  n: Integer;
  f, oldF: HFONT;
begin
  case uMsg of
    WM_PAINT:
      begin
        dc := BeginPaint(h, ps);
        try
          GetClientRect(h, cr);
          en := IsWindowEnabled(h);
          foc := HasFocusIn(h);
          dropped := SendMessage(h, CB_GETDROPPEDSTATE_, 0, 0) <> 0;
          editable := (GetWindowLong(h, GWL_STYLE) and 3) = CBS_DROPDOWN;
          FillBg(dc, cr, ParentBg(h));
          DrawFrame(dc, cr, foc or dropped, IsHot(h), en);
          if not editable then
          begin
            n := GetWindowTextW(h, @buf[0], Length(buf));
            tr := Rect(cr.Left + S(10), cr.Top, cr.Right - S(30), cr.Bottom);
            f := HFONT(SendMessage(h, WM_GETFONT, 0, 0));
            oldF := 0;
            if f <> 0 then
              oldF := SelectObject(dc, f);
            SetBkMode(dc, TRANSPARENT);
            if en then
              SetTextColor(dc, Rgb(ClrInk))
            else
              SetTextColor(dc, Rgb(ClrMuted));
            DrawTextW(dc, @buf[0], n, tr, DT_SINGLELINE or DT_VCENTER or DT_LEFT or DT_END_ELLIPSIS or DT_NOPREFIX);
            if oldF <> 0 then
              SelectObject(dc, oldF);
          end;
          DrawChevron(dc, cr.Right - S(15), (cr.Top + cr.Bottom) div 2, S(4), dropped, ChevronColor(foc or dropped, en));
        finally
          EndPaint(h, ps);
        end;
        Result := 0;
      end;
    WM_ERASEBKGND:
      Result := 1;
    WM_SETFOCUS, WM_KILLFOCUS, WM_ENABLE:
      begin
        Result := DefSubclassProc(h, uMsg, wP, lP);
        InvalidateRect(h, nil, False);
      end;
    WM_MOUSEMOVE:
      begin
        if not IsHot(h) then
        begin
          TrackLeave(h);
          InvalidateRect(h, nil, False);
        end;
        Result := DefSubclassProc(h, uMsg, wP, lP);
      end;
    WM_MOUSELEAVE_:
      begin
        RemoveProp(h, PROP_HOT);
        InvalidateRect(h, nil, False);
        Result := DefSubclassProc(h, uMsg, wP, lP);
      end;
  else
    Result := DefSubclassProc(h, uMsg, wP, lP);
  end;
end;

{ ---------- thẻ (TPageControl): kiểu gạch chân hiện đại ---------- }

function TabProc(h: HWND; uMsg: UINT; wP: WPARAM; lP: LPARAM): LRESULT;
var
  ps: TPaintStruct;
  dc: HDC;
  cr, tr, strip: TRect;
  n, i, cur, hot, ix, iy, isz, tx: Integer;
  it: TTCItemW;
  buf: array[0..255] of WideChar;
  il: THandle;
  f, oldF: HFONT;
  ht: TTCHitTest;
  br: HBRUSH;
  pen, oldPen: HPEN;
begin
  case uMsg of
    WM_PAINT:
      begin
        dc := BeginPaint(h, ps);
        try
          GetClientRect(h, cr);
          FillBg(dc, cr, ParentBg(h));
          n := SendMessage(h, TCM_GETITEMCOUNT_, 0, 0);
          cur := SendMessage(h, TCM_GETCURSEL_, 0, 0);
          hot := Integer(PtrInt(GetProp(h, PROP_HOTTAB))) - 1;
          il := THandle(SendMessage(h, TCM_GETIMAGELIST_, 0, 0));
          isz := 0;
          if il <> 0 then
            ImageList_GetIconSize(il, isz, iy);
          f := HFONT(SendMessage(h, WM_GETFONT, 0, 0));
          oldF := 0;
          if f <> 0 then
            oldF := SelectObject(dc, f);
          SetBkMode(dc, TRANSPARENT);
          strip := Rect(cr.Left, cr.Top, cr.Right, cr.Top);
          for i := 0 to n - 1 do
          begin
            SendMessage(h, TCM_GETITEMRECT_, i, LPARAM(@tr));
            if tr.Bottom > strip.Bottom then
              strip.Bottom := tr.Bottom;
            FillChar(it, SizeOf(it), 0);
            it.mask := TCIF_TEXT_ or TCIF_IMAGE_;
            it.pszText := @buf[0];
            it.cchTextMax := Length(buf);
            buf[0] := #0;
            SendMessage(h, TCM_GETITEMW_, i, LPARAM(@it));
            if (i = hot) and (i <> cur) then
            begin
              br := CreateSolidBrush(Rgb(ClrSoft));
              FillRect(dc, Rect(tr.Left + 1, tr.Top + 2, tr.Right - 1, tr.Bottom - 2), br);
              DeleteObject(br);
            end;
            tx := tr.Left + S(10);
            if (il <> 0) and (it.iImage >= 0) then
            begin
              ix := tr.Left + S(10);
              iy := (tr.Top + tr.Bottom - isz) div 2;
              ImageList_Draw(il, it.iImage, dc, ix, iy, 1 {ILD_TRANSPARENT});
              tx := ix + isz + S(6);
            end;
            if i = cur then
              SetTextColor(dc, Rgb(ClrPrimary))
            else if IsWindowEnabled(h) then
              SetTextColor(dc, Rgb(ClrText))
            else
              SetTextColor(dc, Rgb(ClrMuted));
            tr.Left := tx;
            DrawTextW(dc, @buf[0], -1, tr, DT_SINGLELINE or DT_VCENTER or DT_LEFT or DT_HIDEPREFIX or DT_END_ELLIPSIS);
            if i = cur then
            begin
              SendMessage(h, TCM_GETITEMRECT_, i, LPARAM(@tr));
              br := CreateSolidBrush(Rgb(ClrPrimary));
              FillRect(dc, Rect(tr.Left + S(4), tr.Bottom - S(3), tr.Right - S(4), tr.Bottom), br);
              DeleteObject(br);
            end;
          end;
          if oldF <> 0 then
            SelectObject(dc, oldF);
          // một đường kẻ mảnh dưới hàng thẻ
          pen := CreatePen(PS_SOLID, 1, Rgb(ClrLine));
          oldPen := SelectObject(dc, pen);
          MoveToEx(dc, cr.Left, strip.Bottom, nil);
          LineTo(dc, cr.Right, strip.Bottom);
          SelectObject(dc, oldPen);
          DeleteObject(pen);
        finally
          EndPaint(h, ps);
        end;
        Result := 0;
      end;
    WM_ERASEBKGND:
      Result := 1;
    WM_MOUSEMOVE:
      begin
        TrackLeave(h);
        ht.pt := Point(SmallInt(LoWord(lP)), SmallInt(HiWord(lP)));
        ht.flags := 0;
        i := SendMessage(h, TCM_HITTEST_, 0, LPARAM(@ht));
        if i + 1 <> Integer(PtrInt(GetProp(h, PROP_HOTTAB))) then
        begin
          SetProp(h, PROP_HOTTAB, THandle(i + 1));
          InvalidateRect(h, nil, False);
        end;
        Result := DefSubclassProc(h, uMsg, wP, lP);
      end;
    WM_MOUSELEAVE_:
      begin
        RemoveProp(h, PROP_HOT);
        SetProp(h, PROP_HOTTAB, 0);
        InvalidateRect(h, nil, False);
        Result := DefSubclassProc(h, uMsg, wP, lP);
      end;
  else
    Result := DefSubclassProc(h, uMsg, wP, lP);
  end;
end;

{ ---------- hộp kiểm & nút chọn một ---------- }

procedure PaintCheck(h: HWND; dc: HDC);
var
  cr, br_, tr: TRect;
  st, kind, chk, b, x, y: Integer;
  radio, en, foc, hot: Boolean;
  buf: array[0..511] of WideChar;
  n: Integer;
  f, oldF: HFONT;
  pen, oldPen: HPEN;
  brush, oldBr: HBRUSH;
  lb: LOGBRUSH;
  pts: array[0..2] of TPoint;
  c: TWinControl;
  border: COLORREF;
begin
  GetClientRect(h, cr);
  FillBg(dc, cr, ParentBg(h));
  st := GetWindowLong(h, GWL_STYLE);
  kind := st and $F;
  radio := (kind = BS_RADIOBUTTON) or (kind = BS_AUTORADIOBUTTON);
  chk := SendMessage(h, BM_GETCHECK, 0, 0);
  en := IsWindowEnabled(h);
  foc := GetFocus = h;
  hot := IsHot(h);
  // kích thước như ô gốc của Windows (13 px ở 96 DPI) để chữ không bị cắt khi tự co
  b := MulDiv(13, GetDeviceCaps(dc, LOGPIXELSX), 96);
  x := cr.Left;
  y := (cr.Top + cr.Bottom - b) div 2;
  br_ := Rect(x, y, x + b, y + b);
  if not en then
    border := Rgb(ClrLine)
  else if (chk <> 0) or foc then
    border := Rgb(ClrPrimary)
  else if hot then
    border := Rgb($B8A394)
  else
    border := Rgb($B8A394) ;
  pen := CreatePen(PS_SOLID, 1, border);
  if (chk = BST_CHECKED) and not radio and en then
    brush := CreateSolidBrush(Rgb(ClrPrimary))
  else if (chk = BST_CHECKED) and not radio then
    brush := CreateSolidBrush(Rgb(ClrLine))
  else if en then
    brush := CreateSolidBrush(Rgb(clWhite))
  else
    brush := CreateSolidBrush(Rgb(ClrSoft));
  oldPen := SelectObject(dc, pen);
  oldBr := SelectObject(dc, brush);
  if radio then
    Ellipse(dc, br_.Left, br_.Top, br_.Right, br_.Bottom)
  else
    RoundRect(dc, br_.Left, br_.Top, br_.Right, br_.Bottom, S(5), S(5));
  SelectObject(dc, oldBr);
  DeleteObject(brush);
  SelectObject(dc, oldPen);
  DeleteObject(pen);
  if radio and (chk = BST_CHECKED) then
  begin
    brush := CreateSolidBrush(IfThen(en, Rgb(ClrPrimary), Rgb(ClrMuted)));
    pen := CreatePen(PS_SOLID, 1, IfThen(en, Rgb(ClrPrimary), Rgb(ClrMuted)));
    oldPen := SelectObject(dc, pen);
    oldBr := SelectObject(dc, brush);
    InflateRect(br_, -(b div 4) - 1, -(b div 4) - 1);
    Ellipse(dc, br_.Left, br_.Top, br_.Right, br_.Bottom);
    SelectObject(dc, oldBr);
    SelectObject(dc, oldPen);
    DeleteObject(brush);
    DeleteObject(pen);
  end
  else if chk = BST_CHECKED then
  begin
    // dấu tích trắng
    lb.lbStyle := BS_SOLID;
    lb.lbColor := Rgb(clWhite);
    lb.lbHatch := 0;
    pen := ExtCreatePen(PS_GEOMETRIC or PS_SOLID or PS_ENDCAP_ROUND or PS_JOIN_ROUND, Max(2, b div 7), lb, 0, nil);
    oldPen := SelectObject(dc, pen);
    pts[0] := Point(x + b * 25 div 100, y + b * 52 div 100);
    pts[1] := Point(x + b * 43 div 100, y + b * 70 div 100);
    pts[2] := Point(x + b * 76 div 100, y + b * 33 div 100);
    Polyline(dc, pts, 3);
    SelectObject(dc, oldPen);
    DeleteObject(pen);
  end
  else if chk = BST_INDETERMINATE then
  begin
    brush := CreateSolidBrush(Rgb(ClrPrimary));
    FillRect(dc, Rect(x + b div 4, y + b div 2 - 1, x + b - b div 4, y + b div 2 + 1), brush);
    DeleteObject(brush);
  end;
  // chữ
  n := GetWindowTextW(h, @buf[0], Length(buf));
  f := HFONT(SendMessage(h, WM_GETFONT, 0, 0));
  oldF := 0;
  if f <> 0 then
    oldF := SelectObject(dc, f);
  SetBkMode(dc, TRANSPARENT);
  c := FindControl(h);
  if not en then
    SetTextColor(dc, Rgb(ClrMuted))
  else if (c <> nil) and (c.Font.Color <> clDefault) and (c.Font.Color <> clWindowText) then
    SetTextColor(dc, Rgb(c.Font.Color))
  else
    SetTextColor(dc, Rgb(ClrText));
  tr := Rect(x + b + MulDiv(b, 3, 13), cr.Top, cr.Right, cr.Bottom);
  DrawTextW(dc, @buf[0], n, tr, DT_SINGLELINE or DT_VCENTER or DT_LEFT or DT_HIDEPREFIX);
  if oldF <> 0 then
    SelectObject(dc, oldF);
end;

function CheckProc(h: HWND; uMsg: UINT; wP: WPARAM; lP: LPARAM): LRESULT;
var
  ps: TPaintStruct;
  dc: HDC;
begin
  case uMsg of
    WM_PAINT:
      begin
        dc := BeginPaint(h, ps);
        try
          PaintCheck(h, dc);
        finally
          EndPaint(h, ps);
        end;
        Result := 0;
      end;
    WM_ERASEBKGND:
      Result := 1;
    WM_MOUSEMOVE:
      begin
        if not IsHot(h) then
        begin
          TrackLeave(h);
          InvalidateRect(h, nil, False);
        end;
        Result := DefSubclassProc(h, uMsg, wP, lP);
      end;
    WM_MOUSELEAVE_:
      begin
        RemoveProp(h, PROP_HOT);
        InvalidateRect(h, nil, False);
        Result := DefSubclassProc(h, uMsg, wP, lP);
      end;
    // nút Windows tự vẽ ngay khi đổi trạng thái (không qua WM_PAINT) → vẽ lại kiểu mới ngay sau đó
    BM_SETCHECK_, BM_SETSTATE_, WM_LBUTTONDOWN, WM_LBUTTONUP, WM_LBUTTONDBLCLK, WM_KEYDOWN, WM_KEYUP,
    WM_SETFOCUS, WM_KILLFOCUS, WM_ENABLE, WM_SETTEXT, WM_UPDATEUISTATE_, WM_CAPTURECHANGED:
      begin
        Result := DefSubclassProc(h, uMsg, wP, lP);
        if IsWindow(h) then
        begin
          InvalidateRect(h, nil, False);
          UpdateWindow(h);
        end;
      end;
  else
    Result := DefSubclassProc(h, uMsg, wP, lP);
  end;
end;

function SkinProc(h: HWND; uMsg: UINT; wP: WPARAM; lP: LPARAM; uId: UINT_PTR; dwRef: DWORD_PTR): LRESULT; stdcall;
begin
  if uMsg = WM_NCDESTROY then
  begin
    RemoveWindowSubclass(h, SUBCLASSPROC(@SkinProc), uId);
    RemoveProp(h, PROP_SKIN);
    RemoveProp(h, PROP_HOT);
    RemoveProp(h, PROP_HOTTAB);
    Exit(DefSubclassProc(h, uMsg, wP, lP));
  end;
  try
    case dwRef of
      K_EDIT: Result := EditProc(h, uMsg, wP, lP);
      K_COMBO: Result := ComboProc(h, uMsg, wP, lP);
      K_UPDOWN: Result := UpDownProc(h, uMsg, wP, lP);
      K_TAB: Result := TabProc(h, uMsg, wP, lP);
      K_CHECK: Result := CheckProc(h, uMsg, wP, lP);
    else
      Result := DefSubclassProc(h, uMsg, wP, lP);
    end;
  except
    Result := DefSubclassProc(h, uMsg, wP, lP);
  end;
end;

{ ---------- gắn vào điều khiển ---------- }

procedure Attach(h: HWND; Kind: PtrUInt);
begin
  if (h = 0) or (GetProp(h, PROP_SKIN) <> 0) then
    Exit;
  SetProp(h, PROP_SKIN, Kind);
  SetWindowSubclass(h, SUBCLASSPROC(@SkinProc), 1, Kind);
  if Kind = K_EDIT then
    SetWindowPos(h, 0, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED)
  else if Kind = K_UPDOWN then
    FitUpDownNow(h)
  else
    InvalidateRect(h, nil, True);
end;

function InPlaceEditor(C: TControl): Boolean;
begin
  Result := (C.Parent is TCustomGrid) or (C.Parent is TCustomListView) or (C.Parent is TCustomTreeView);
end;

procedure SkinTree(W: TWinControl);
var
  i: Integer;
  c: TControl;
  u: HWND;
begin
  for i := 0 to W.ControlCount - 1 do
  begin
    c := W.Controls[i];
    if not (c is TWinControl) or not c.Visible or not TWinControl(c).HandleAllocated then
      Continue;
    if (c is TCustomEdit) and (TWinAccess(c).BorderStyle <> bsNone) and not InPlaceEditor(c) then
    begin
      Attach(TWinControl(c).Handle, K_EDIT);
      if c is TCustomFloatSpinEdit then
      begin
        u := UpDownOf(TWinControl(c).Handle);
        if u <> 0 then
          Attach(u, K_UPDOWN);
      end;
    end
    else if (c is TCustomComboBox) and not InPlaceEditor(c) then
      Attach(TWinControl(c).Handle, K_COMBO)
    else if (c is TCustomTabControl) and
      ((GetWindowLong(TWinControl(c).Handle, GWL_STYLE) and (TCS_BOTTOM_ or TCS_VERTICAL_)) = 0) then
      Attach(TWinControl(c).Handle, K_TAB)
    else if (c is TCustomCheckBox) and not InPlaceEditor(c) and
      ((GetWindowLong(TWinControl(c).Handle, GWL_STYLE) and BS_PUSHLIKE_) = 0) and
      ((GetWindowLong(TWinControl(c).Handle, GWL_STYLE) and $F) in [BS_CHECKBOX, BS_AUTOCHECKBOX, BS_3STATE, BS_AUTO3STATE,
        BS_RADIOBUTTON, BS_AUTORADIOBUTTON]) then
      Attach(TWinControl(c).Handle, K_CHECK);
    if TWinControl(c).ControlCount > 0 then
      SkinTree(TWinControl(c));
  end;
end;

function SkinnedAncestor(h: HWND): HWND;
begin
  Result := h;
  while (Result <> 0) and (GetProp(Result, PROP_SKIN) = 0) do
    Result := GetParent(Result);
end;

procedure TSkinIdle.Idle(Sender: TObject; var Done: Boolean);
var
  i: Integer;
  f, a: HWND;
begin
  // đổi tiêu điểm: vẽ lại khung ô cũ & ô mới (ô chọn gõ được – tiêu điểm nằm ở ô nhập con)
  f := GetFocus;
  if f <> GLastFocus then
  begin
    a := SkinnedAncestor(GLastFocus);
    if a <> 0 then
      RedrawSkin(a);
    a := SkinnedAncestor(f);
    if a <> 0 then
      RedrawSkin(a);
    GLastFocus := f;
  end;
  if GetTickCount64 - GLastScan < 300 then
    Exit;
  GLastScan := GetTickCount64;
  for i := 0 to Screen.FormCount - 1 do
    if Screen.Forms[i].Visible and Screen.Forms[i].HandleAllocated then
      SkinTree(Screen.Forms[i]);
end;

procedure SkinInit;
begin
  if GIdle <> nil then
    Exit;
  GIdle := TSkinIdle.Create;
  Application.AddOnIdleHandler(@GIdle.Idle);
end;

{$ELSE}

procedure SkinInit;
begin
end;

{$ENDIF}

end.
