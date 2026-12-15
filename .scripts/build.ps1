Param(
    [string] $srcDirectory,
    [string] $sdkPath,
    [string] $gamePath,
    [string] $config
)
$ScriptDirectory = Split-Path $MyInvocation.MyCommand.Path
$common = Join-Path -Path $ScriptDirectory "X2ModBuildCommon\build_common.ps1"
. ($common)

if ([string]::IsNullOrEmpty($sdkPath) -or !(Test-Path (Join-Path $sdkPath "Binaries\Win64\XComGame.com"))) { $sdkPath = "E:\SteamLibrary\steamapps\common\XCOM 2 War of the Chosen SDK" }
if ([string]::IsNullOrEmpty($gamePath) -or !(Test-Path (Join-Path $gamePath "Binaries\Win64\XCom2.exe"))) { $gamePath = "E:\SteamLibrary\steamapps\common\XCOM 2\XCom2-WarOfTheChosen" }
if ([string]::IsNullOrEmpty($srcDirectory)) { $srcDirectory = Split-Path $ScriptDirectory -Parent }

$builder = [BuildProject]::new("HybridSniper", $srcDirectory, $sdkPath, $gamePath)
$hl = "E:\SteamLibrary\steamapps\workshop\content\268500\1134256495\Src"
if (Test-Path $hl) { $builder.IncludeSrc($hl) }
if ($config -eq "debug") { $builder.EnableDebug() }
$builder.InvokeBuild()
