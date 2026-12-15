// Drives the coil glow on the Hybrid Sniper.
// The fire visualization calls StartCharge() at the same moment the charge sound starts.
// The coils then heat up the way real metal does (dark red -> cherry -> orange -> yellow -> white),
// reach full heat right before the blast in the sound, and cool down after the shot.
class HybridSniper_HeatController extends Actor config(HybridSniper);

var config float CHARGE_TIME;
var config float COOL_TIME;
var config float COOL_START;
var config name COIL_MESH_NAME;
var config float GLOW_STRENGTH;
var config float COIL_DELAY;
var config string CHARGE_SOUND;
var config string QUICK_SOUND;
var config float LIGHT_BRIGHTNESS;
var config float LIGHT_RADIUS;
var config float FALLBACK_AIM_TIME;
var config name LIGHT_SOCKET;
var config float EXPLOSION_SCALE;
var config name EXPLOSION_FX;
var float ShotWindow;

// Steam venting from the coils while they cool down
var config array<name> VENT_BONES;
var config string VENT_FX;
var config array<name> SMOKE_BONES;
var config string SMOKE_FX;
var config float VENT_TIME;
var ParticleSystem VentPS, SmokePS;
var bool bFXLoaded;
var array<ParticleSystemComponent> VentPSCs;
var float VentTimer;
var config string HEAT_SMOKE_FX;
var config float HEAT_SMOKE_START;
var config float HEAT_SMOKE_INTERVAL;
var ParticleSystem HeatSmokePS;
var float HeatSmokeTimer;
var int HeatSmokeIndex;

// Glow light made from the game's own weapon flashlight effect (the game's lighting always respects it)
struct HYFlash { var vector Loc; var rotator Rot; };
var config string FLASH_FX;
var config name FLASH_SOCKET;
var config array<HYFlash> FLASHES;
var config float FLASH_ON_HEAT;
var config name HOLD_ANIM;
var config float QUICK_TIME;
var config float OW_HEAT;
var config float OW_WARM_TIME;
var config float VENT_INTERVAL;
var bool bQuick;
var bool bOver;
var name CurAbility;
var SoundCue QuickCue;       // ladelyden for reaksjonsskudd, spilles så smellet treffer skuddet
var float RealStart;         // virkelig tid da ladingen startet (reaksjonsskudd går i sakte film)
var bool bQuickSoundPlayed;
var float VertCheck;
var array<Texture2D> IconRefs;   // holder ikonene i minnet så HUD-en kan vise dem
var config float OVER_GLOW;
var config float OVER_COOL_MULT;
var float QuickStart;
var float IdleHeat;
var float OWCheckTimer;
var float VentPulse;
var array<Actor> SeenProj;
var config bool AUTO_SYNC;
var config float RUN_SPEED;
var vector LastPawnLoc;
var float MoveCheck;
var config float HOLD_TIME;
var config bool HOLD_SETAIM;
var ParticleSystem FlashPS;
var array<ParticleSystemComponent> FlashPSCs;
var bool bFlashOn;

var HybridSniper_CoilLight CoilLight;
var bool bLightAttached;

var XComWeapon Weapon;
var MaterialInstanceConstant MIC;
var float Charge;
var float Heat;
var bool bCharging;
var float ChargeTime;
var bool bSawAim;
var float AimTime;

function Init(XComWeapon InWeapon)
{
	Weapon = InWeapon;
	CoilLight = new(self) class'HybridSniper_CoilLight';
	CoilLight.Radius = LIGHT_RADIUS;
	CoilLight.SetLightProperties(0.0);
	class'X2DownloadableContentInfo_HybridSniper'.static.LoadIcons(IconRefs);
}

// Called from X2Action_HybridCharge when the charge sound starts.
function StartCharge(optional bool bQuickCharge, optional bool bOvercharge, optional name AbilityName)
{
	bQuick = bQuickCharge;
	CurAbility = AbilityName;
	QuickCue = none;
	RealStart = WorldInfo.RealTimeSeconds;
	bQuickSoundPlayed = false;
	bOver = bOvercharge;
	QuickStart = FMax(Heat, Charge);
	bCharging = true;
	ChargeTime = 0.0;
	Charge = bQuick ? QuickStart : 0.0;
	Heat = 0.0;
	bSawAim = false;
	HeatSmokeTimer = 0.0;
	HeatSmokeIndex = 0;
	AimTime = 0.0;
	SnapshotProjectiles();
	`log("HybridSniper: charge started, light attached =" @ bLightAttached);
}

// The glow sits on its own attachment, SM_HY_CoilGlow, on the HY_Coil socket.
function bool EnsureMIC()
{
	local SkeletalMeshComponent WeaponMesh, Part;
	local int i;

	if (MIC != none)
		return true;
	WeaponMesh = SkeletalMeshComponent(Weapon.Mesh);
	if (WeaponMesh == none)
		return false;
	for (i = 0; i < WeaponMesh.Attachments.Length; i++)
	{
		Part = SkeletalMeshComponent(WeaponMesh.Attachments[i].Component);
		if (Part != none && Part.SkeletalMesh != none && Part.SkeletalMesh.Name == COIL_MESH_NAME)
		{
			MIC = Part.CreateAndSetMaterialInstanceConstant(0);
			return MIC != none;
		}
	}
	return false;
}

// The light is attached straight to the rifle, so it moves with it and is rendered with it.
function EnsureLight()
{
	local SkeletalMeshComponent WeaponMesh;
	if (bLightAttached || CoilLight == none)
		return;
	WeaponMesh = SkeletalMeshComponent(Weapon.Mesh);
	if (WeaponMesh == none || WeaponMesh.SkeletalMesh == none)
		return;
	if (WeaponMesh.GetSocketByName(LIGHT_SOCKET) != none)
		WeaponMesh.AttachComponentToSocket(CoilLight, LIGHT_SOCKET);
	else
		WeaponMesh.AttachComponent(CoilLight, '');
	bLightAttached = true;
}

event Tick(float DeltaTime)
{
	local XComUnitPawnNativeBase Pawn;
	local bool bAiming;
	local LinearColor GlowC;
	local float T, QuickLead, RealEl;

	if (Weapon == none || Weapon.bDeleteMe)
	{
		Destroy();
		return;
	}
	EnsureLight();

	Pawn = Weapon.m_kPawn;
	bAiming = Pawn != none && Pawn.AimEnabled;
	UpdateRunSpeed(Pawn, DeltaTime);

	if (bCharging)
	{
		ChargeTime += DeltaTime;
		if (bQuick)
		{
			QuickLead = FMax(class'X2Ability_HybridSniper'.static.GetFireLead(CurAbility, true), 0.3);
			RealEl = WorldInfo.RealTimeSeconds - RealStart;
			Charge = QuickStart + (1.0 - QuickStart) * FClamp(RealEl / QuickLead, 0.0, 1.0);
			if (!bQuickSoundPlayed && QuickCue != none && Pawn != none && RealEl >= QuickLead - QUICK_TIME)
			{
				bQuickSoundPlayed = true;
				Pawn.PlaySound(QuickCue, true);
			}
		}
		else
			Charge = FClamp((ChargeTime - COIL_DELAY) / FMax(CHARGE_TIME, 0.05), 0.0, 1.0);
		if (bAiming)
			bSawAim = true;
		// Røyk/damp begynner å sive ut av coilene mens de varmes opp
		if (Charge >= HEAT_SMOKE_START && HEAT_SMOKE_INTERVAL > 0.0)
		{
			HeatSmokeTimer -= DeltaTime;
			if (HeatSmokeTimer <= 0.0)
			{
				HeatSmokeTimer = HEAT_SMOKE_INTERVAL;
				PuffHeatSmoke();
			}
		}
		// The shot is over when our projectile appears (exact), or as a fallback a while after full charge
		if (NewProjectileFired() || (CurAbility == '' && bSawAim && !bAiming && Charge > 0.5 && !bQuick) || ChargeTime > (CurAbility != '' ? 14.0 : (bQuick ? QUICK_TIME : COIL_DELAY + CHARGE_TIME) + COOL_START + 1.5))
		{
			bCharging = false;
			Heat = FMax(Charge, 0.0);
			Charge = 0.0;
			ShotWindow = 4.0;   // look for our explosion for a few seconds after the shot
			StartVenting();
			AimTime = -8.0;   // no fallback re-heat right after our own shot
		}
	}
	else
	{
		// Fallback for shots that do not use our visualization (for example overwatch)
		if (bAiming)
		{
			AimTime += DeltaTime;
			if (AimTime > FALLBACK_AIM_TIME && Heat <= IdleHeat + 0.01)
			{
				StartCharge();
				ChargeTime = COIL_DELAY + CHARGE_TIME * 0.6;
			}
		}
		else
			AimTime = 0.0;
		// On overwatch the coils are kept warm (orange-red); otherwise they cool to dark
		OWCheckTimer -= DeltaTime;
		if (OWCheckTimer <= 0.0)
		{
			OWCheckTimer = 0.5;
			IdleHeat = IsOnOverwatch() ? OW_HEAT : 0.0;
		}
		if (Heat > IdleHeat)
			Heat = FMax(IdleHeat, Heat - DeltaTime / FMax(COOL_TIME * (bOver ? OVER_COOL_MULT : 1.0), 0.05));
		if (Heat <= IdleHeat) bOver = false;
		else
			Heat = FMin(IdleHeat, Heat + DeltaTime / FMax(OW_WARM_TIME, 0.05));
	}

	if (VentTimer > 0.0)
	{
		VentTimer -= DeltaTime;
		VentPulse -= DeltaTime;
		if (VentPulse <= 0.0 && VentTimer > 0.0)
		{
			VentPulse = VENT_INTERVAL;
			SpawnVentBurst();
		}
		if (VentTimer <= 0.0)
			StopVenting();
	}

	if (ShotWindow > 0.0)
	{
		ShotWindow -= DeltaTime;
		ShrinkExplosion();
	}

	T = FMax(Charge, Heat);
	if (EnsureMIC())
	{
		MIC.SetScalarParameterValue('HY_Charge', Charge);
		MIC.SetScalarParameterValue('HY_Heat', Heat);
		GlowC = HeatColour(T);
		MIC.SetVectorParameterValue('HY_GlowColor', GlowC);
	}
	UpdateLight(T);
	UpdateFlash(T);
}

function LoadFX()
{
	if (bFXLoaded)
		return;
	bFXLoaded = true;
	if (VENT_FX != "")
		VentPS = ParticleSystem(DynamicLoadObject(VENT_FX, class'ParticleSystem', true));
	if (SMOKE_FX != "")
		SmokePS = ParticleSystem(DynamicLoadObject(SMOKE_FX, class'ParticleSystem', true));
	if (FLASH_FX != "")
		FlashPS = ParticleSystem(DynamicLoadObject(FLASH_FX, class'ParticleSystem', true));
	if (HEAT_SMOKE_FX != "")
		HeatSmokePS = ParticleSystem(DynamicLoadObject(HEAT_SMOKE_FX, class'ParticleSystem', true));
	`log("HybridSniper: vent fx loaded =" @ VentPS @ "smoke fx loaded =" @ SmokePS);
}

// Steam bursts out of the side vents and heat smoke rises off the coils while they cool
// Tung rifle: soldaten beveger seg litt tregere (animasjonen spilles saktere mens han går/løper)
function UpdateRunSpeed(XComUnitPawnNativeBase Pawn, float DeltaTime)
{
	local float Speed, VertSpeed;
	local vector Delta;
	if (Pawn == none || RUN_SPEED <= 0.0 || RUN_SPEED >= 1.0 || DeltaTime <= 0.0)
		return;
	Delta = Pawn.Location - LastPawnLoc;
	LastPawnLoc = Pawn.Location;
	Speed = VSize2D(Delta) / DeltaTime;
	VertSpeed = Abs(Delta.Z) / DeltaTime;
	// Klatring, hopp ned og fall går i vanlig fart
	if (VertSpeed > 40.0 || Pawn.Physics == PHYS_Falling || Pawn.Physics == PHYS_Flying || Pawn.Physics == PHYS_Ladder)
		VertCheck = 0.8;
	else
		VertCheck -= DeltaTime;
	if (Speed > 60.0 && !Pawn.AimEnabled && !bCharging && VertCheck <= 0.0)
		MoveCheck = 0.25;
	else
		MoveCheck -= DeltaTime;
	if (VertCheck > 0.0)
		MoveCheck = 0.0;
	Pawn.CustomTimeDilation = (MoveCheck > 0.0) ? RUN_SPEED : 1.0;
}

function SnapshotProjectiles()
{
	local X2UnifiedProjectile P;
	SeenProj.Length = 0;
	foreach DynamicActors(class'X2UnifiedProjectile', P)
		SeenProj.AddItem(P);
}

// True the moment a new projectile shows up while we charge = the shot just went off.
// Also teaches the visualization how long the fire animation really takes, so the next
// shot lands exactly on the blast in the sound.
function bool NewProjectileFired()
{
	local X2UnifiedProjectile P;
	local float Err, NewLead, OldLead, Target;
	if (ChargeTime < 0.15)
		return false;
	foreach DynamicActors(class'X2UnifiedProjectile', P)
	{
		if (SeenProj.Find(P) != INDEX_NONE)
			continue;
		SeenProj.AddItem(P);
		Charge = 1.0;
		if (bQuick && AUTO_SYNC)
		{
			// Reaksjonsskudd: mål i virkelig tid hvor lenge det går fra ladingen starter til skuddet
			OldLead = class'X2Ability_HybridSniper'.static.GetFireLead(CurAbility, true);
			Err = (WorldInfo.RealTimeSeconds - RealStart) - OldLead;
			NewLead = FClamp(OldLead + Err * 0.9, 0.3, 10.0);
			`log("HybridSniper:" @ CurAbility @ "reaction shot" @ (WorldInfo.RealTimeSeconds - RealStart) @ "real s after charge start, lead" @ OldLead @ "->" @ NewLead @ "sound played =" @ bQuickSoundPlayed);
			class'X2Ability_HybridSniper'.static.SetFireLead(CurAbility, true, NewLead);
		}
		else if (AUTO_SYNC && class'X2Ability_HybridSniper'.default.CHARGE_TO_SHOT > 1.0)
		{
			// Hver evne har sin egen tid fra skyteanimasjonen starter til skuddet går
			Target = bQuick ? QUICK_TIME : class'X2Ability_HybridSniper'.default.CHARGE_TO_SHOT;
			OldLead = class'X2Ability_HybridSniper'.static.GetFireLead(CurAbility, bQuick);
			Err = ChargeTime - Target;
			NewLead = FClamp(OldLead + Err * 0.9, 0.1, Target - 0.1);
			`log("HybridSniper:" @ CurAbility @ "shot at" @ ChargeTime @ "s after charge start (target" @ Target $ "), lead" @ OldLead @ "->" @ NewLead);
			class'X2Ability_HybridSniper'.static.SetFireLead(CurAbility, bQuick, NewLead);
		}
		return true;
	}
	return false;
}

function bool IsOnOverwatch()
{
	local XGUnit U;
	local XComGameState_Unit UnitState;
	if (Weapon.m_kPawn == none)
		return false;
	U = XGUnit(Weapon.m_kPawn.GetGameUnit());
	if (U == none)
		return false;
	UnitState = U.GetVisualizedGameState();
	return UnitState != none && UnitState.ReserveActionPoints.Find(class'X2CharacterTemplateManager'.default.OverwatchReserveActionPoint) != INDEX_NONE;
}

// Steam bursts out of the side vents and heat smoke rises off the coils while they cool
function StartVenting()
{
	LoadFX();
	VentTimer = VENT_TIME;
	VentPulse = VENT_INTERVAL;
	`log("HybridSniper: shot - venting, emitters =" @ SpawnVentBurst());
}

function int SpawnVentBurst()
{
	local SkeletalMeshComponent WeaponMesh;
	local int i, n;
	WeaponMesh = SkeletalMeshComponent(Weapon.Mesh);
	if (WeaponMesh == none || WorldInfo.MyEmitterPool == none)
		return 0;
	for (i = 0; i < VENT_BONES.Length; i++)
		n += SpawnAt(VentPS, WeaponMesh, VENT_BONES[i]);
	for (i = 0; i < SMOKE_BONES.Length; i++)
		n += SpawnAt(SmokePS, WeaponMesh, SMOKE_BONES[i]);
	return n;
}

function int SpawnAt(ParticleSystem PS, SkeletalMeshComponent WeaponMesh, name Bone)
{
	local ParticleSystemComponent PSC;
	if (PS == none || WeaponMesh.MatchRefBone(Bone) == INDEX_NONE)
		return 0;
	PSC = WorldInfo.MyEmitterPool.SpawnEmitterMeshAttachment(PS, WeaponMesh, Bone, false);
	if (PSC == none)
		return 0;
	VentPSCs.AddItem(PSC);
	return 1;
}

function PuffHeatSmoke()
{
	local SkeletalMeshComponent WeaponMesh;
	LoadFX();
	WeaponMesh = SkeletalMeshComponent(Weapon.Mesh);
	if (WeaponMesh == none || WorldInfo.MyEmitterPool == none || SMOKE_BONES.Length == 0)
		return;
	SpawnAt(HeatSmokePS, WeaponMesh, SMOKE_BONES[HeatSmokeIndex % SMOKE_BONES.Length]);
	HeatSmokeIndex++;
}

function UpdateFlash(float T)
{
	local SkeletalMeshComponent WeaponMesh;
	local ParticleSystemComponent PSC;
	local int i;

	if (T >= FLASH_ON_HEAT && !bFlashOn)
	{
		LoadFX();
		WeaponMesh = SkeletalMeshComponent(Weapon.Mesh);
		if (FlashPS == none || WeaponMesh == none || WorldInfo.MyEmitterPool == none)
			return;
		bFlashOn = true;
		for (i = 0; i < FLASHES.Length; i++)
		{
			PSC = WorldInfo.MyEmitterPool.SpawnEmitterMeshAttachment(FlashPS, WeaponMesh, FLASH_SOCKET, true, FLASHES[i].Loc, FLASHES[i].Rot);
			if (PSC != none)
				FlashPSCs.AddItem(PSC);
		}
		`log("HybridSniper: flash lights on =" @ FlashPSCs.Length);
	}
	else if (T < FLASH_ON_HEAT && bFlashOn)
	{
		bFlashOn = false;
		for (i = 0; i < FlashPSCs.Length; i++)
			if (FlashPSCs[i] != none)
				FlashPSCs[i].DeactivateSystem();
		FlashPSCs.Length = 0;
	}
}

function StopVenting()
{
	local int i;
	for (i = 0; i < VentPSCs.Length; i++)
		if (VentPSCs[i] != none)
			VentPSCs[i].DeactivateSystem();
	VentPSCs.Length = 0;
}

// The projectile spawns its explosion through the emitter pool; shrink ours to EXPLOSION_SCALE.
function ShrinkExplosion()
{
	local ParticleSystemComponent PSC;
	local int i;
	if (WorldInfo.MyEmitterPool == none || EXPLOSION_SCALE <= 0.0)
		return;
	for (i = 0; i < WorldInfo.MyEmitterPool.ActiveComponents.Length; i++)
	{
		PSC = WorldInfo.MyEmitterPool.ActiveComponents[i];
		if (PSC != none && PSC.Template != none && PSC.Template.Name == EXPLOSION_FX && PSC.Scale > EXPLOSION_SCALE + 0.001)
		{
			PSC.SetScale(EXPLOSION_SCALE);
			`log("HybridSniper: explosion shrunk to" @ EXPLOSION_SCALE);
		}
	}
}

function UpdateLight(float T)
{
	local LinearColor L;
	local Color C;
	local float M;
	if (CoilLight == none)
		return;
	L = HeatTint(T);
	M = FMax(L.R, FMax(L.G, L.B));
	if (T <= 0.02 || M <= 0.0001)
	{
		CoilLight.SetLightProperties(0.0);
		return;
	}
	C.R = byte(255.0 * L.R / M); C.G = byte(255.0 * L.G / M); C.B = byte(255.0 * L.B / M); C.A = 255;
	CoilLight.SetLightProperties(LIGHT_BRIGHTNESS * HeatIntensity(T), C);
}

// Incandescence colour of hot steel, like a blacksmith's colour chart.
// 0 = cold, then faint red, dark cherry, cherry, orange-red, orange, yellow, pale yellow, white.
function LinearColor HeatTint(float T)
{
	local LinearColor A, B, C;
	local float S;
	T = FClamp(T, 0.0, 1.0);
	if (T < 0.12)      { A = MakeLC(0.00, 0.000, 0.000); B = MakeLC(0.30, 0.010, 0.000); S = T / 0.12; }
	else if (T < 0.28) { A = MakeLC(0.30, 0.010, 0.000); B = MakeLC(0.60, 0.030, 0.000); S = (T - 0.12) / 0.16; }
	else if (T < 0.42) { A = MakeLC(0.60, 0.030, 0.000); B = MakeLC(0.90, 0.080, 0.005); S = (T - 0.28) / 0.14; }
	else if (T < 0.56) { A = MakeLC(0.90, 0.080, 0.005); B = MakeLC(1.00, 0.200, 0.015); S = (T - 0.42) / 0.14; }
	else if (T < 0.70) { A = MakeLC(1.00, 0.200, 0.015); B = MakeLC(1.00, 0.400, 0.050); S = (T - 0.56) / 0.14; }
	else if (T < 0.82) { A = MakeLC(1.00, 0.400, 0.050); B = MakeLC(1.00, 0.680, 0.180); S = (T - 0.70) / 0.12; }
	else if (T < 0.92) { A = MakeLC(1.00, 0.680, 0.180); B = MakeLC(1.00, 0.860, 0.480); S = (T - 0.82) / 0.10; }
	else               { A = MakeLC(1.00, 0.860, 0.480); B = MakeLC(1.00, 0.970, 0.880); S = (T - 0.92) / 0.08; }
	C.R = A.R + (B.R - A.R) * S;
	C.G = A.G + (B.G - A.G) * S;
	C.B = A.B + (B.B - A.B) * S;
	C.A = 1.0;
	return C;
}

// Hot metal gets brighter very fast as it heats (much faster than linear).
function float HeatIntensity(float T)
{
	T = FClamp(T, 0.0, 1.0);
	return 0.04 + 0.96 * T * T * T;
}

function LinearColor HeatColour(float T)
{
	local LinearColor C;
	local float S;
	C = HeatTint(T);
	S = GLOW_STRENGTH * HeatIntensity(T) * (bOver ? OVER_GLOW : 1.0);
	C.R *= S; C.G *= S; C.B *= S; C.A = 1.0;
	return C;
}

static function LinearColor MakeLC(float R, float G, float B)
{
	local LinearColor C;
	C.R = R; C.G = G; C.B = B; C.A = 1.0;
	return C;
}

defaultproperties
{
	bHidden=true
	TickGroup=TG_PostAsyncWork
}
