// Oppdragstypen "Veil's Lab" (bygger på spillets Recover-oppdrag, men med fast kart og uten tidsfrist)
class X2MissionSet_HybridSniper extends X2MissionSet;

static function array<X2DataTemplate> CreateTemplates()
{
	local array<X2DataTemplate> Templates;
	Templates.AddItem(AddMissionTemplate('HybridVeilLab'));
	return Templates;
}
