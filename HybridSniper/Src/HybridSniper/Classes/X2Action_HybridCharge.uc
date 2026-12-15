// Starts the charge: plays the charge sound and tells the rifle's heat controller to start heating the coils,
// so the sound and the glow always start together.
class X2Action_HybridCharge extends X2Action;

var SoundCue ChargeCue;
var bool bQuick;
var bool bOvercharge;
var name AbilityName;

function HybridSniper_HeatController FindController()
{
	local HybridSniper_HeatController Ctrl;
	foreach `XWORLDINFO.AllActors(class'HybridSniper_HeatController', Ctrl)
	{
		if (Ctrl.Weapon != none && Ctrl.Weapon.m_kPawn == UnitPawn)
			return Ctrl;
	}
	return none;
}

simulated state Executing
{
	function DoCharge()
	{
		local HybridSniper_HeatController Ctrl;
		Ctrl = FindController();
		if (Ctrl != none)
		{
			Ctrl.StartCharge(bQuick, bOvercharge, AbilityName);
			if (bQuick)
			{
				// Reaksjonsskudd går i sakte film: kontrolleren spiller lyden i riktig øyeblikk
				Ctrl.QuickCue = ChargeCue;
				ChargeCue = none;
			}
		}
		else
			`log("HybridSniper: no heat controller found for" @ UnitPawn);
		if (ChargeCue != none && UnitPawn != none)
			UnitPawn.PlaySound(ChargeCue, true);
		HoldAimPose();
	}

	// Fryser soldaten i siktestillingen fra skyteanimasjonen mens rifla lades,
	// i stedet for at han står med rifla pekende ned/opp etter å ha gått ut av dekning
	function HoldAimPose()
	{
		local CustomAnimParams P;
		if (UnitPawn == none)
			return;
		// Løft rifla mot målet (samme som spillet gjør når soldaten går ut av dekning uten trinn-animasjon)
		if (class'HybridSniper_HeatController'.default.HOLD_SETAIM)
		{
			UnitPawn.UpdateAimProfile();
			UnitPawn.SetAiming(true, 0.5f, 'AimOrigin', true);
		}
		if (class'HybridSniper_HeatController'.default.HOLD_ANIM == '')
			return;
		P.AnimName = class'HybridSniper_HeatController'.default.HOLD_ANIM;
		P.StartOffsetTime = class'HybridSniper_HeatController'.default.HOLD_TIME;
		P.PlayRate = 0.001;
		P.BlendTime = 0.5;
		if (UnitPawn.GetAnimTreeController().CanPlayAnimation(P.AnimName))
			UnitPawn.GetAnimTreeController().PlayFullBodyDynamicAnim(P);
		else
			`log("HybridSniper: cannot play hold anim" @ P.AnimName);
	}
Begin:
	DoCharge();
	CompleteAction();
}

DefaultProperties
{
	TimeoutSeconds = 5.0
}
