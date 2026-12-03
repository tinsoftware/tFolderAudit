{ tFolderAudit – hằng số thương hiệu tinsoftware (theo TS-SKILL / BRAND.md).
  Màu logo chỉ dùng cho logo & nhận diện; màu nút / chữ giao diện dùng bộ màu UI bên dưới. }
unit tfa_brand;

{$mode objfpc}{$H+}

interface

const
  AppName      = 'tFolderAudit';
  AppNameRest  = 'FolderAudit';            // phần sau chữ "t" (màu xanh #3d9bff)
  AppVersion   = '1.0.0';
  AppTagline   = 'Dung lượng & phân quyền thư mục';
  AppTaglineFull = 'tFolderAudit – Báo cáo dung lượng & phân quyền ổ đĩa, thư mục';
  Developer    = 'tinsoftware';
  DeveloperUrl = 'https://tinsoftware.net';
  DeveloperEmail = 'tinsoftware89@gmail.com';
  PrivacyNote  = 'tFolderAudit quét hoàn toàn trên máy này, không gửi tên file, đường dẫn hay báo cáo lên mạng.';

  { Bộ màu nhận diện (hex cho HTML) }
  HexTDark   = '#FDE047';  // chữ "t" / "tin" trên nền tối
  HexTLight  = '#F87171';  // chữ "t" / "tin" trên nền sáng
  HexBlue    = '#3d9bff';  // phần còn lại của tên app, chữ "software"
  HexLogoBlue = '#60A5FA';

  { Màu giao diện (hex cho HTML / PDF) }
  HexNavy    = '#0F172A';  // thanh đầu
  HexNavy2   = '#1E293B';
  HexInk     = '#0F172A';
  HexText    = '#334155';
  HexMuted   = '#64748B';
  HexLine    = '#E2E8F0';
  HexSoft    = '#F1F5F9';
  HexPrimary = '#2563EB';  // nút hành động chính
  HexWarn    = '#D97706';
  HexDanger  = '#DC2626';
  HexOk      = '#15803D';

  { Logo lục giác (SVG) – dùng trong báo cáo HTML }
  LogoSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="44" height="44">' +
    '<defs><linearGradient id="tfag" x1="0.2" y1="0" x2="0.8" y2="1">' +
    '<stop offset="0" stop-color="#FDE047"/><stop offset="0.5" stop-color="#9FC3D0"/>' +
    '<stop offset="1" stop-color="#60A5FA"/></linearGradient></defs>' +
    '<path d="M128 14 L226.7 71 L226.7 185 L128 242 L29.3 185 L29.3 71 Z" fill="none" ' +
    'stroke="url(#tfag)" stroke-width="22" stroke-linejoin="round"/>' +
    '<path d="M66 92 a8 8 0 0 1 8-8 h34 l12 13 h62 a8 8 0 0 1 8 8 v72 a8 8 0 0 1 -8 8 h-108 ' +
    'a8 8 0 0 1 -8-8 Z" fill="#F87171"/>' +
    '<rect x="88" y="138" width="16" height="32" rx="3" fill="#fff"/>' +
    '<rect x="120" y="118" width="16" height="52" rx="3" fill="#fff"/>' +
    '<rect x="152" y="128" width="16" height="42" rx="3" fill="#FDE047"/></svg>';

  { Phông chữ hệ sinh thái: Chakra Petch (tiêu đề, số, nút) + Exo 2 (nội dung) }
  FontHead = 'Chakra Petch';
  FontBody = 'Exo 2';

implementation

end.
