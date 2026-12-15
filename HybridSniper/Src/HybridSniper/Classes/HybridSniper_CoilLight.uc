// Point light for the hot coils. Dynamic, no shadows, so it lights the soldier and the ground around the rifle.
class HybridSniper_CoilLight extends PointLightComponent;

defaultproperties
{
	Brightness=0.0
	Radius=520.0
	FalloffExponent=2.0
	CastShadows=FALSE
	CastStaticShadows=FALSE
	CastDynamicShadows=FALSE
	bForceDynamicLight=TRUE
	MinRoughness=1.0
	bEnabled=TRUE
	LightingChannels=(BSP=TRUE,Static=TRUE,Dynamic=TRUE,CompositeDynamic=TRUE,bInitialized=TRUE)
}
