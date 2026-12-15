// Lager oppdraget så snart forskningen som låser det opp er ferdig
class X2EventListener_HybridSniper extends X2EventListener;

static function array<X2DataTemplate> CreateTemplates()
{
	local array<X2DataTemplate> Templates;
	local X2EventListenerTemplate Template;

	`CREATE_X2TEMPLATE(class'X2EventListenerTemplate', Template, 'HybridSniperMissionSpawner');
	Template.RegisterInStrategy = true;
	Template.AddEvent('ResearchCompleted', OnResearchCompleted);
	Templates.AddItem(Template);

	return Templates;
}

static function EventListenerReturn OnResearchCompleted(Object EventData, Object EventSource, XComGameState GameState, Name Event, Object CallbackData)
{
	local XComGameState_Tech TechState;
	TechState = XComGameState_Tech(EventData);
	if (TechState != none && TechState.GetMyTemplateName() == class'X2StrategyElement_HybridSniper'.default.SPAWN_TECH)
		class'X2StrategyElement_HybridSniper'.static.TrySpawn();
	return ELR_NoInterrupt;
}

static function EventListenerReturn OnCheckTable(Object EventData, Object EventSource, XComGameState GameState, Name Event, Object CallbackData)
{
	FixVeilTable();
	return ELR_NoInterrupt;
}

// Bordet er en kopi av ADVENT-kisten med kisten skjult og vår modell i Mesh. Vi finner det som spillet
// faktisk plasserte som mål i oppdraget, og legger bordmodellen på samme sted hvis den mangler.
static function FixVeilTable()
{
	local XComGameState_BattleData Battle;
	local XComGameState_InteractiveObject Obj;
	local XComInteractiveLevelActor A;
	local StaticMeshComponent Comp, C;
	local StaticMesh SM;
	local bool bHas;
	local int Found;

	Battle = XComGameState_BattleData(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_BattleData', true));
	if (Battle == none || Battle.MapData.ActiveMission.sType != "Recover_HybridVeil")
		return;
	SM = StaticMesh(DynamicLoadObject("HybridSniperContent.VeilTable.SM_HY_VeilTable", class'StaticMesh', true));

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_InteractiveObject', Obj)
	{
		if (Obj.ArchetypePath == "")
			continue;
		Found++;
		A = XComInteractiveLevelActor(Obj.GetVisualizer());
		if (A == none)
		{
			`log("HybridSniper: maal uten synlig objekt, arketype=" $ Obj.ArchetypePath,, 'HybridSniper');
			continue;
		}
		bHas = false;
		foreach A.ComponentList(class'StaticMeshComponent', C)
			if (C != A.Mesh && C.StaticMesh == SM && SM != none)
				bHas = true;
		if (bHas)
			continue;
		`log("HybridSniper: maal" @ A @ "arketype=" $ Obj.ArchetypePath @ "objarketype=" $ PathName(A.ObjectArchetype) @ "sted=" $ A.Location @ "skjult=" $ A.bHidden @ "mesh=" $ (A.Mesh != none ? PathName(A.Mesh.StaticMesh) : "ingen") @ "modell lastet=" $ (SM != none),, 'HybridSniper');
		if (SM == none)
			continue;
		Comp = new(A) class'StaticMeshComponent';
		Comp.SetStaticMesh(SM);
		Comp.SetLightEnvironment(A.LightEnvironment);
		A.AttachComponent(Comp);
		A.SetHidden(false);
		`log("HybridSniper: bordmodell lagt til",, 'HybridSniper');
	}
	if (Found == 0)
		`log("HybridSniper: spillet har ikke plassert noe maal i dette oppdraget",, 'HybridSniper');
}
