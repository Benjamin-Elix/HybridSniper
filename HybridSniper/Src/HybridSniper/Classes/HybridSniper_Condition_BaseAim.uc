// Sant bare når soldatens EGEN grunn-aim (fra rang og trening) er under grensen.
// Våpenets -30, sikter, PCS-er, bånd-bonuser og midlertidige effekter teller ikke med.
class HybridSniper_Condition_BaseAim extends X2Condition;

var int AimLimit;

event name CallMeetsCondition(XComGameState_BaseObject kTarget)
{
	local XComGameState_Unit UnitState;
	UnitState = XComGameState_Unit(kTarget);
	if (UnitState == none)
		return 'AA_NotAUnit';
	if (UnitState.GetBaseStat(eStat_Offense) < AimLimit)
		return 'AA_Success';
	return 'AA_ValueCheckFailed';
}
