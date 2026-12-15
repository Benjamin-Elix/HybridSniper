// The Hybrid Sniper can only crit when a Laser Sight is fitted.
// Without one, every shot taken with the rifle loses all crit chance (flanking, perks, everything).
class HybridSniper_Effect_LaserCrit extends X2Effect_Persistent;

function GetToHitModifiers(XComGameState_Effect EffectState, XComGameState_Unit Attacker, XComGameState_Unit Target, XComGameState_Ability AbilityState, class<X2AbilityToHitCalc> ToHitType, bool bMelee, bool bFlanking, bool bIndirectFire, out array<ShotModifierInfo> ShotModifiers)
{
	local XComGameState_Item Weapon;
	local array<name> Upgrades;
	local ShotModifierInfo Info;

	if (AbilityState == none)
		return;
	Weapon = AbilityState.GetSourceWeapon();
	if (Weapon == none || Weapon.GetMyTemplateName() != 'HybridSniper')
		return;

	Upgrades = Weapon.GetMyWeaponUpgradeTemplateNames();
	if (Upgrades.Find('CritUpgrade_Bsc') != INDEX_NONE || Upgrades.Find('CritUpgrade_Adv') != INDEX_NONE || Upgrades.Find('CritUpgrade_Sup') != INDEX_NONE)
		return;

	Info.ModType = eHit_Crit;
	Info.Value = -1000;
	Info.Reason = "No Laser Sight";
	ShotModifiers.AddItem(Info);
}

// A crit with the rifle does BASEDAMAGE Crit plus a random 0..CRIT_EXTRA_MAX on top (4 + 0..4 = 4-8 by default).
// Only rolled when the damage is actually applied, so the shot preview stays stable.
function int GetAttackingDamageModifier(XComGameState_Effect EffectState, XComGameState_Unit Attacker, Damageable TargetDamageable, XComGameState_Ability AbilityState, const out EffectAppliedData AppliedData, const int CurrentDamage, optional XComGameState NewGameState)
{
	local XComGameState_Item Weapon;

	if (NewGameState == none || AbilityState == none || AppliedData.AbilityResultContext.HitResult != eHit_Crit)
		return 0;
	if (class'X2Item_HybridSniper'.default.CRIT_EXTRA_MAX <= 0)
		return 0;
	Weapon = AbilityState.GetSourceWeapon();
	if (Weapon == none || Weapon.GetMyTemplateName() != 'HybridSniper')
		return 0;

	return `SYNC_RAND(class'X2Item_HybridSniper'.default.CRIT_EXTRA_MAX + 1);
}

defaultproperties
{
	DuplicateResponse = eDupe_Ignore
	EffectName = "HybridSniperLaserCrit"
}
