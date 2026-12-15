// Rekyl: skytteren tar skade hvis Aim er under grensen. Ville skaden drept, blir soldaten slått bevisstløs i stedet.
class X2Ability_HybridSniper extends X2Ability config(HybridSniper);

var config int RECOIL_DAMAGE;
var config int RECOIL_AIM_LIMIT;
var config float AIM_HOLD_TIME;
var config float SPLASH_RADIUS;
var config int SPLASH_DAMAGE;
var config int SPLASH_SPREAD;
var config float SOUND_DELAY;
var config float CHARGE_TO_SHOT;
var config float FIRE_LEAD;
var config array<name> QUICK_CHARGE_ABILITIES;
var config array<name> FULL_CHARGE_ABILITIES;
var config name OVERHEAT_EFFECT;
var config int OVERCHARGE_SPLASH_SPREAD;
var config int OVERCHARGE_SPLASH_PLUSONE;
var config int OVERCHARGE_CHARGES;
var config int OVERCHARGE_ENV_DAMAGE;
var config int OVERCHARGE_MIN_AMMO;
var config bool OVERCHARGE_OVERHEATS;
var config float OVERCHARGE_SPLASH_RADIUS;
var config int OVERCHARGE_SPLASH_DAMAGE;
var config int OVERCHARGE_COOLDOWN;
var config int RAIL_COOLDOWN;
var config string ICON_CHARGED;
var config string ICON_OVERCHARGE;
var config string ICON_RAILLANCE;
var config string ICON_HEAVY;
var config bool RAIL_HITS_ALLIES;
var config array<name> LEAD_ABILITIES;   // evner med egen FIRE_LEAD (skyteanimasjonen deres er raskere/tregere)
var config array<float> LEAD_TIMES;
var config float QUICK_FIRE_LEAD;
var config int RAIL_AMMO;                 // skudd Rail Lance koster
var config int RAIL_WIDTH;                // ekstra ruter i bredden på Rail Lance         // reaksjonsskudd: tid fra skyteanimasjonen starter til skuddet går

static function array<X2DataTemplate> CreateTemplates()
{
	local array<X2DataTemplate> Templates;
	Templates.AddItem(CreateRecoil());
	Templates.AddItem(CreateHybridFire());
	Templates.AddItem(CreateHeavy());
	Templates.AddItem(CreateOvercharge());
	Templates.AddItem(CreateRailLance());
	return Templates;
}

static function X2AbilityTemplate CreateRecoil()
{
	local X2AbilityTemplate Template;
	local X2AbilityTrigger_EventListener Trigger;
	local X2Condition_UnitStatCheck Survives, WouldDie;
	local HybridSniper_Condition_BaseAim AimCheck;
	local X2Effect_ApplyWeaponDamage Damage;
	local X2Effect_Persistent KnockOut;

	`CREATE_X2ABILITY_TEMPLATE(Template, 'HybridSniper_Recoil');
	Template.AbilitySourceName = 'eAbilitySource_Debuff';
	Template.eAbilityIconBehaviorHUD = eAbilityIconBehavior_NeverShow;
	Template.IconImage = default.ICON_HEAVY;
	Template.Hostility = eHostility_Neutral;
	Template.AbilityToHitCalc = default.DeadEye;
	Template.AbilityTargetStyle = default.SelfTarget;
	Template.AbilityShooterConditions.AddItem(default.LivingShooterProperty);

	// Rekyl bare så lenge soldatens grunn-aim er under grensen (våpenets -30 teller ikke)
	AimCheck = new class'HybridSniper_Condition_BaseAim';
	AimCheck.AimLimit = default.RECOIL_AIM_LIMIT;
	Template.AbilityShooterConditions.AddItem(AimCheck);

	Trigger = new class'X2AbilityTrigger_EventListener';
	Trigger.ListenerData.Deferral = ELD_OnStateSubmitted;
	Trigger.ListenerData.EventID = 'AbilityActivated';
	Trigger.ListenerData.Filter = eFilter_Unit;
	Trigger.ListenerData.EventFn = RecoilListener;
	Template.AbilityTriggers.AddItem(Trigger);

	// Overlever: vanlig skade
	Damage = new class'X2Effect_ApplyWeaponDamage';
	Damage.bIgnoreBaseDamage = true;
	Damage.EffectDamageValue.Damage = default.RECOIL_DAMAGE;
	Damage.EffectDamageValue.DamageType = 'Melee';
	Damage.bIgnoreArmor = true;
	Damage.bAllowFreeKill = false;
	Damage.bAllowWeaponUpgrade = false;
	Survives = new class'X2Condition_UnitStatCheck';
	Survives.AddCheckStat(eStat_HP, default.RECOIL_DAMAGE, eCheck_GreaterThan);
	Damage.TargetConditions.AddItem(Survives);
	Template.AddTargetEffect(Damage);

	// Ville dødd: slått bevisstløs i stedet
	KnockOut = class'X2StatusEffects'.static.CreateUnconsciousStatusEffect();
	WouldDie = new class'X2Condition_UnitStatCheck';
	WouldDie.AddCheckStat(eStat_HP, default.RECOIL_DAMAGE, eCheck_LessThanOrEqual);
	KnockOut.TargetConditions.AddItem(WouldDie);
	Template.AddTargetEffect(KnockOut);

	Template.bShowActivation = true;
	Template.bSkipFireAction = true;
	Template.FrameAbilityCameraType = eCameraFraming_Never;
	Template.BuildNewGameStateFn = TypicalAbility_BuildGameState;
	Template.BuildVisualizationFn = TypicalAbility_BuildVisualization;
	return Template;
}

// Utløses når eieren bruker en angrepsevne med denne rifla
static function EventListenerReturn RecoilListener(Object EventData, Object EventSource, XComGameState GameState, Name EventID, Object CallbackData)
{
	local XComGameState_Ability Fired, Recoil;
	local XComGameStateContext_Ability Context;

	Fired = XComGameState_Ability(EventData);
	Recoil = XComGameState_Ability(CallbackData);
	if (Fired == none || Recoil == none)
		return ELR_NoInterrupt;

	Context = XComGameStateContext_Ability(GameState.GetContext());
	if (Context == none || Context.InterruptionStatus == eInterruptionStatus_Interrupt)
		return ELR_NoInterrupt;

	if (Fired.SourceWeapon.ObjectID != Recoil.SourceWeapon.ObjectID)
		return ELR_NoInterrupt;
	if (Fired.GetMyTemplate() == none || Fired.GetMyTemplate().Hostility != eHostility_Offensive)
		return ELR_NoInterrupt;

	Recoil.AbilityTriggerAgainstSingleTarget(Recoil.OwnerStateObject, false);
	return ELR_NoInterrupt;
}

// Vanlig snikskytterskudd, men soldaten holder siktet lenger før skuddet, så coilene rekker å lades opp synlig
static function X2AbilityTemplate CreateHybridFire()
{
	local X2AbilityTemplate Template;
	Template = class'X2Ability_WeaponCommon'.static.Add_SniperStandardFire('HybridSniper_Fire');
	Template.IconImage = default.ICON_CHARGED;
	SetupHybridShot(Template, default.SPLASH_RADIUS, default.SPLASH_DAMAGE, default.SPLASH_SPREAD, 0);
	Template.DamagePreviewFn = HybridShotDamagePreview;
	return Template;
}

// Uten valgt mål viser spillet bare sprutskaden (2-4). Vis riflas egen skade i stedet.
static function bool HybridShotDamagePreview(XComGameState_Ability AbilityState, StateObjectReference TargetRef, out WeaponDamageValue MinDamagePreview, out WeaponDamageValue MaxDamagePreview, out int AllowsShield)
{
	local XComGameState_Item Weapon;
	local X2WeaponTemplate WeaponTemplate;
	if (TargetRef.ObjectID > 0)
		return false;
	Weapon = AbilityState.GetSourceWeapon();
	if (Weapon == none)
		return false;
	WeaponTemplate = X2WeaponTemplate(Weapon.GetMyTemplate());
	if (WeaponTemplate == none)
		return false;
	MinDamagePreview = WeaponTemplate.BaseDamage;
	MaxDamagePreview = WeaponTemplate.BaseDamage;
	MinDamagePreview.Damage = WeaponTemplate.BaseDamage.Damage - WeaponTemplate.BaseDamage.Spread;
	MaxDamagePreview.Damage = WeaponTemplate.BaseDamage.Damage + WeaponTemplate.BaseDamage.Spread;
	if (WeaponTemplate.BaseDamage.PlusOne > 0)
		MaxDamagePreview.Damage += 1;
	return true;
}

// Felles for våre skudd: egen treffberegning uten krit, sprut, overoppheting og lading.
static function SetupHybridShot(X2AbilityTemplate Template, float SplashRadius, int SplashDamage, int SplashSpread, int SplashPlusOne)
{
	local X2AbilityToHitCalc_StandardAim Aim;
	local X2AbilityMultiTarget_Radius Radius;
	local X2Effect_ApplyWeaponDamage Splash;

	Template.BuildVisualizationFn = HybridShot_BuildVisualization;

	// Egen kopi: den delte "SimpleStandardAim" brukes av alle vanlige skudd i spillet og må ikke endres
	// Krit er lov, men HybridSniper_Effect_LaserCrit (lagt paa i CreateHeavy) fjerner all krit-sjanse
	// saa lenge rifla ikke har Laser Sight montert.
	Aim = new class'X2AbilityToHitCalc_StandardAim';
	Aim.bAllowCrit = true;
	Template.AbilityToHitCalc = Aim;
	Template.AbilityToHitOwnerOnMissCalc = Aim;

	Template.AbilityShooterConditions.AddItem(OverheatCondition());

	if (SplashRadius > 0)
	{
		Radius = new class'X2AbilityMultiTarget_Radius';
		Radius.fTargetRadius = SplashRadius;
		Radius.bAddPrimaryTargetAsMultiTarget = false;
		Radius.bExcludeSelfAsTargetIfWithinRadius = true;
		Template.AbilityMultiTargetStyle = Radius;

		Splash = new class'X2Effect_ApplyWeaponDamage';
		Splash.bIgnoreBaseDamage = true;
		Splash.bExplosiveDamage = true;
		Splash.EffectDamageValue.Damage = SplashDamage;
		Splash.EffectDamageValue.Spread = SplashSpread;
		Splash.EffectDamageValue.PlusOne = SplashPlusOne;
		Splash.EffectDamageValue.DamageType = 'Explosion';
		Template.AddMultiTargetEffect(Splash);
	}
}

static function X2Condition_UnitEffects OverheatCondition()
{
	local X2Condition_UnitEffects C;
	C = new class'X2Condition_UnitEffects';
	C.AddExcludeEffect(default.OVERHEAT_EFFECT, 'AA_WeaponOverheated');
	return C;
}

// OVERCHARGE: coilene lades over grensen. Mer skade og større eksplosjon, men rifla overopphetes.
static function X2AbilityTemplate CreateOvercharge()
{
	local X2AbilityTemplate Template;
	local X2AbilityCost_Ammo AmmoCost;
	local X2AbilityCost_ActionPoints ActionPointCost;
	local X2AbilityCooldown Cooldown;
	local X2AbilityCharges Charges;
	local X2AbilityCost_Charges ChargeCost;
	local X2AbilityTarget_Cursor Cursor;
	local X2AbilityMultiTarget_Radius Radius;
	local X2Effect_ApplyWeaponDamage Blast;
	local X2Condition_UnitProperty UnitProp;
	local X2Effect_Persistent Overheat;

	`CREATE_X2ABILITY_TEMPLATE(Template, 'HybridSniper_Overcharge');

	// Koster et fast antall skudd (mer verdi med større magasin)
	AmmoCost = new class'X2AbilityCost_Ammo';
	AmmoCost.iAmmo = default.OVERCHARGE_MIN_AMMO;
	Template.AbilityCosts.AddItem(AmmoCost);
	ActionPointCost = new class'X2AbilityCost_ActionPoints';
	ActionPointCost.bAddWeaponTypicalCost = true;
	ActionPointCost.bConsumeAllPoints = true;
	Template.AbilityCosts.AddItem(ActionPointCost);

	Charges = new class'X2AbilityCharges';
	Charges.InitialCharges = default.OVERCHARGE_CHARGES;
	Template.AbilityCharges = Charges;
	ChargeCost = new class'X2AbilityCost_Charges';
	ChargeCost.NumCharges = 1;
	Template.AbilityCosts.AddItem(ChargeCost);

	Cooldown = new class'X2AbilityCooldown';
	Cooldown.iNumTurns = default.OVERCHARGE_COOLDOWN;
	Template.AbilityCooldown = Cooldown;

	// Treffer alltid punktet du velger, som en granat
	Template.AbilityToHitCalc = default.DeadEye;

	// Sikt på et punkt på bakken (sett ovenfra), ikke på en fiende
	Cursor = new class'X2AbilityTarget_Cursor';
	Cursor.bRestrictToSquadsightRange = true;
	Template.AbilityTargetStyle = Cursor;

	Radius = new class'X2AbilityMultiTarget_Radius';
	Radius.fTargetRadius = default.OVERCHARGE_SPLASH_RADIUS;
	Radius.bExcludeSelfAsTargetIfWithinRadius = true;
	Template.AbilityMultiTargetStyle = Radius;

	Blast = new class'X2Effect_ApplyWeaponDamage';
	Blast.bIgnoreBaseDamage = true;
	Blast.bExplosiveDamage = true;
	Blast.EffectDamageValue.Damage = default.OVERCHARGE_SPLASH_DAMAGE;
	Blast.EffectDamageValue.Spread = default.OVERCHARGE_SPLASH_SPREAD;
	Blast.EffectDamageValue.PlusOne = default.OVERCHARGE_SPLASH_PLUSONE;
	Blast.EffectDamageValue.DamageType = 'Explosion';
	Blast.EnvironmentalDamageAmount = default.OVERCHARGE_ENV_DAMAGE;
	Template.AddMultiTargetEffect(Blast);

	UnitProp = new class'X2Condition_UnitProperty';
	UnitProp.ExcludeDead = true;
	UnitProp.ExcludeFriendlyToSource = false;
	Template.AbilityMultiTargetConditions.AddItem(UnitProp);

	Template.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
	Template.AbilityShooterConditions.AddItem(OverheatCondition());
	Template.AddShooterEffectExclusions();

	if (default.OVERCHARGE_OVERHEATS)
	{
		Overheat = new class'X2Effect_Persistent';
		Overheat.EffectName = default.OVERHEAT_EFFECT;
		Overheat.BuildPersistentEffect(2, false, true, false, eGameRule_PlayerTurnEnd);
		Overheat.SetDisplayInfo(ePerkBuff_Penalty, class'X2DownloadableContentInfo_HybridSniper'.default.strHY_OverheatName, class'X2DownloadableContentInfo_HybridSniper'.default.strHY_OverheatDesc, default.ICON_OVERCHARGE, true);
		Overheat.DuplicateResponse = eDupe_Refresh;
		Template.AddShooterEffect(Overheat);
	}

	Template.AbilityTriggers.AddItem(default.PlayerInputTrigger);
	Template.AbilitySourceName = 'eAbilitySource_Standard';
	Template.eAbilityIconBehaviorHUD = eAbilityIconBehavior_AlwaysShow;
	Template.IconImage = default.ICON_OVERCHARGE;
	Template.ShotHUDPriority = class'UIUtilities_Tactical'.const.CLASS_SQUADDIE_PRIORITY;
	Template.TargetingMethod = class'X2TargetingMethod_RocketLauncher';   // stopper ved vegger, som rakettkasteren
	Template.bUsesFiringCamera = true;
	Template.CinescriptCameraType = "StandardGunFiring";

	Template.BuildNewGameStateFn = TypicalAbility_BuildGameState;
	Template.BuildVisualizationFn = HybridShot_BuildVisualization;
	Template.SuperConcealmentLoss = class'X2AbilityTemplateManager'.default.SuperConcealmentStandardShotLoss;
	Template.ChosenActivationIncreasePerUse = class'X2AbilityTemplateManager'.default.StandardShotChosenActivationIncreasePerUse;
	return Template;
}

// RAIL LANCE: skuddet går tvers gjennom alt i en rett linje og treffer alle fiender på veien.
static function X2AbilityTemplate CreateRailLance()
{
	local X2AbilityTemplate Template;
	local X2AbilityCost_Ammo AmmoCost;
	local X2AbilityCost_ActionPoints ActionPointCost;
	local X2Effect_ApplyWeaponDamage Damage;
	local X2AbilityTarget_Cursor Cursor;
	local X2AbilityMultiTarget_Line Line;
	local X2Condition_UnitProperty UnitProp;
	local X2AbilityToHitCalc_StandardAim Aim;
	local X2AbilityCooldown Cooldown;

	`CREATE_X2ABILITY_TEMPLATE(Template, 'HybridSniper_RailLance');

	AmmoCost = new class'X2AbilityCost_Ammo';
	AmmoCost.iAmmo = default.RAIL_AMMO;
	Template.AbilityCosts.AddItem(AmmoCost);
	ActionPointCost = new class'X2AbilityCost_ActionPoints';
	ActionPointCost.bAddWeaponTypicalCost = true;
	ActionPointCost.bConsumeAllPoints = true;
	Template.AbilityCosts.AddItem(ActionPointCost);

	Cooldown = new class'X2AbilityCooldown';
	Cooldown.iNumTurns = default.RAIL_COOLDOWN;
	Template.AbilityCooldown = Cooldown;

	Aim = new class'X2AbilityToHitCalc_StandardAim';
	Aim.bGuaranteedHit = true;
	Aim.bAllowCrit = false;
	Template.AbilityToHitCalc = Aim;

	Damage = new class'X2Effect_ApplyWeaponDamage';
	Template.AddMultiTargetEffect(Damage);

	Cursor = new class'X2AbilityTarget_Cursor';
	Cursor.bRestrictToSquadsightRange = true;
	Template.AbilityTargetStyle = Cursor;

	Line = new class'X2AbilityMultiTarget_Line';
	Line.bSightRangeLimited = false;
	Line.TileWidthExtension = default.RAIL_WIDTH;   // går så langt banen rekker, ikke bare til soldatens synsvidde
	Template.AbilityMultiTargetStyle = Line;

	Template.AbilityShooterConditions.AddItem(default.LivingShooterProperty);
	Template.AbilityShooterConditions.AddItem(OverheatCondition());
	Template.AddShooterEffectExclusions();

	UnitProp = new class'X2Condition_UnitProperty';
	UnitProp.ExcludeFriendlyToSource = !default.RAIL_HITS_ALLIES;
	UnitProp.ExcludeDead = true;
	Template.AbilityMultiTargetConditions.AddItem(UnitProp);

	Template.AbilityTriggers.AddItem(default.PlayerInputTrigger);
	Template.AbilitySourceName = 'eAbilitySource_Standard';
	Template.eAbilityIconBehaviorHUD = eAbilityIconBehavior_AlwaysShow;
	Template.IconImage = default.ICON_RAILLANCE;
	Template.ShotHUDPriority = class'UIUtilities_Tactical'.const.CLASS_SQUADDIE_PRIORITY + 1;
	Template.TargetingMethod = class'HybridSniper_TargetingMethod_RailLine';
	Template.bUsesFiringCamera = true;
	Template.CinescriptCameraType = "StandardGunFiring";

	Template.BuildNewGameStateFn = TypicalAbility_BuildGameState;
	Template.BuildVisualizationFn = HybridShot_BuildVisualization;
	Template.SuperConcealmentLoss = class'X2AbilityTemplateManager'.default.SuperConcealmentStandardShotLoss;
	Template.ChosenActivationIncreasePerUse = class'X2AbilityTemplateManager'.default.StandardShotChosenActivationIncreasePerUse;
	return Template;
}

// Tung: lavere bevegelse så lenge soldaten bærer rifla
static function X2AbilityTemplate CreateHeavy()
{
	local X2AbilityTemplate Template;
	local X2Effect_PersistentStatChange Stat;
	local HybridSniper_Effect_LaserCrit LaserCrit;

	`CREATE_X2ABILITY_TEMPLATE(Template, 'HybridSniper_Heavy');
	Template.AbilitySourceName = 'eAbilitySource_Debuff';
	Template.eAbilityIconBehaviorHUD = eAbilityIconBehavior_NeverShow;
	Template.Hostility = eHostility_Neutral;
	Template.bDisplayInUITacticalText = false;
	Template.AbilityToHitCalc = default.DeadEye;
	Template.AbilityTargetStyle = default.SelfTarget;
	Template.AbilityTriggers.AddItem(default.UnitPostBeginPlayTrigger);

	Stat = new class'X2Effect_PersistentStatChange';
	Stat.BuildPersistentEffect(1, true, false, false);
	Stat.AddPersistentStatChange(eStat_Mobility, -class'X2Item_HybridSniper'.default.MOBILITY_PENALTY);
	// Vises som passiv ikon på soldaten
	Stat.SetDisplayInfo(ePerkBuff_Passive, class'X2DownloadableContentInfo_HybridSniper'.default.strHY_HeavyName, class'X2DownloadableContentInfo_HybridSniper'.default.strHY_HeavyDesc, default.ICON_HEAVY, true, , 'eAbilitySource_Debuff');
	Template.AddTargetEffect(Stat);

	// Ingen krit med rifla uten Laser Sight (gjelder alle skudd med den, ogsaa Deadeye osv.)
	LaserCrit = new class'HybridSniper_Effect_LaserCrit';
	LaserCrit.BuildPersistentEffect(1, true, false, false);
	Template.AddTargetEffect(LaserCrit);

	Template.BuildNewGameStateFn = TypicalAbility_BuildGameState;
	return Template;
}

static function HybridFire_BuildVisualization(XComGameState VisualizeGameState)
{
	HybridShot_BuildVisualization(VisualizeGameState);
}

// Used for our shot and (patched in OnPostTemplatesCreated) Deadeye, overwatch shots, Kill Zone etc.
// Only adds the coil charge when the shot is fired with the Hybrid Sniper.
static function HybridShot_BuildVisualization(XComGameState VisualizeGameState)
{
	local XComGameStateContext_Ability Ctx;
	local XComGameState_Item Item;

	TypicalAbility_BuildVisualization(VisualizeGameState);

	Ctx = XComGameStateContext_Ability(VisualizeGameState.GetContext());
	if (Ctx == none)
		return;
	Item = XComGameState_Item(`XCOMHISTORY.GetGameStateForObjectID(Ctx.InputContext.ItemObject.ObjectID));
	if (Item == none || Item.GetMyTemplateName() != 'HybridSniper')
		return;
	`log("HybridSniper: vis for" @ Ctx.InputContext.AbilityTemplateName,, 'HybridSniper');
	AddChargeChain(VisualizeGameState, default.QUICK_CHARGE_ABILITIES.Find(Ctx.InputContext.AbilityTemplateName) != INDEX_NONE);
}

// Tid fra skyteanimasjonen starter til skuddet går, for denne evnen
static function float GetFireLead(name AbilityName, bool bQuick)
{
	local int i;
	i = default.LEAD_ABILITIES.Find(AbilityName);
	if (i != INDEX_NONE && i < default.LEAD_TIMES.Length)
		return default.LEAD_TIMES[i];
	return bQuick ? default.QUICK_FIRE_LEAD : default.FIRE_LEAD;
}

// Justeres automatisk etter hvert skudd (AUTO_SYNC), så lyd og glød treffer skuddet
static function SetFireLead(name AbilityName, bool bQuick, float NewLead)
{
	local int i;
	i = default.LEAD_ABILITIES.Find(AbilityName);
	if (i != INDEX_NONE && i < default.LEAD_TIMES.Length)
		default.LEAD_TIMES[i] = NewLead;
	else if (bQuick)
		default.QUICK_FIRE_LEAD = NewLead;
	else
		default.FIRE_LEAD = NewLead;
}

static function AddChargeChain(XComGameState VisualizeGameState, bool bQuick)
{
	local XComGameStateVisualizationMgr VisMgr;
	local X2Action FireAction, ChargeParent;
	local X2Action_TimedWait SettleWait, ChargeWait;
	local VisualizationActionMetadata Meta;
	local X2Action_HybridCharge ChargeAction;
	local name AbilityName;

	VisMgr = `XCOMVISUALIZATIONMGR;
	FireAction = VisMgr.GetNodeOfType(VisMgr.BuildVisTree, class'X2Action_Fire');
	if (FireAction == none || FireAction.ParentActions.Length == 0)
	{
		`log("HybridSniper: ingen lading lagt til, fire=" $ FireAction @ "foreldre=" $ (FireAction != none ? FireAction.ParentActions.Length : -1),, 'HybridSniper');
		return;
	}
	Meta = FireAction.Metadata;
	AbilityName = XComGameStateContext_Ability(VisualizeGameState.GetContext()).InputContext.AbilityTemplateName;
	ChargeParent = FireAction.ParentActions[0];

	if (!bQuick)
	{
		// 1) soldaten løfter rifla og sikter litt
		SettleWait = X2Action_TimedWait(class'X2Action_TimedWait'.static.AddToVisualizationTree(Meta, VisualizeGameState.GetContext(), true, ChargeParent));
		SettleWait.DelayTimeSec = default.SOUND_DELAY;
		ChargeParent = SettleWait;
	}
	// 2) oppvarming (+ ladelyd ved fullt skudd)
	ChargeAction = X2Action_HybridCharge(class'X2Action_HybridCharge'.static.AddToVisualizationTree(Meta, VisualizeGameState.GetContext(), true, ChargeParent));
	ChargeAction.bQuick = bQuick;
	ChargeAction.bOvercharge = AbilityName == 'HybridSniper_Overcharge';
	ChargeAction.AbilityName = AbilityName;
	ChargeAction.ChargeCue = SoundCue(DynamicLoadObject(bQuick ? class'HybridSniper_HeatController'.default.QUICK_SOUND : class'HybridSniper_HeatController'.default.CHARGE_SOUND, class'SoundCue', true));
	// 3) skuddet går når coilene er hvite
	ChargeWait = X2Action_TimedWait(class'X2Action_TimedWait'.static.AddToVisualizationTree(Meta, VisualizeGameState.GetContext(), true, ChargeAction));
	ChargeWait.DelayTimeSec = bQuick ? 0.0 : FMax(0.0, default.CHARGE_TO_SHOT - GetFireLead(AbilityName, false));
}
