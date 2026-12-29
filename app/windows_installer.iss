; Inno Setup script for the Windows installer. Installs for the current user, no admin needed.
[Setup]
AppId={{6E1B7C52-4C0B-4F5B-9B6E-2D1F0A7C8A11}
AppName=Arrows
AppVersion=1.0.0
DefaultDirName={localappdata}\Programs\Arrows
DefaultGroupName=Arrows
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
OutputDir=dist
OutputBaseFilename=Arrows-Windows-Setup
SetupIconFile=windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\arrows.exe
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
Compression=lzma2
SolidCompression=yes

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Tasks]
Name: desktopicon; Description: "Put an icon on the desktop"

[Icons]
Name: "{group}\Arrows"; Filename: "{app}\arrows.exe"
Name: "{autodesktop}\Arrows"; Filename: "{app}\arrows.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\arrows.exe"; Description: "Play now"; Flags: nowait postinstall skipifsilent
