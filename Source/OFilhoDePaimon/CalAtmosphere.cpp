#include "CoastGameMode.h"

#include "Components/DirectionalLightComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Components/SkyLightComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/ExponentialHeightFog.h"
#include "Engine/PostProcessVolume.h"
#include "Engine/SkyLight.h"
#include "EngineUtils.h"

namespace
{
struct FCalLighting
{
    float Pitch, Yaw, Lux, Sky, Fog, Exposure, Bloom;
    FColor Sun;
    FLinearColor Mist;
};

const FCalLighting Looks[] = {
    {-34, -38, 6300, 1.10f, .013f, -4.53f, .18f, FColor(255,238,221),FLinearColor(.37f,.46f,.52f)},
    {-51, -33, 3100, 1.42f, .025f, -4.10f, .15f, FColor(222,233,253),FLinearColor(.36f,.46f,.55f)},
    {-17, -56, 3900, .89f, .021f, -4.28f, .23f, FColor(255,220,181),FLinearColor(.30f,.40f,.56f)}
};
}

FText ACoastGameMode::ApplyVillageLighting(int32 Preset)
{
    LightingPreset = FMath::Clamp(Preset,0,2);
    const FCalLighting& Style = Looks[LightingPreset];
    for (TActorIterator<ADirectionalLight> It(GetWorld()); It; ++It)
    {
        It->SetActorRotation(FRotator(Style.Pitch,Style.Yaw,0));
        It->GetLightComponent()->SetIntensity(Style.Lux);
        It->GetLightComponent()->SetLightColor(FLinearColor::FromSRGBColor(Style.Sun));
        break;
    }
    for (TActorIterator<ASkyLight> It(GetWorld()); It; ++It)
    {
        It->GetLightComponent()->SetIntensity(Style.Sky);
        break;
    }
    for (TActorIterator<AExponentialHeightFog> It(GetWorld()); It; ++It)
    {
        UExponentialHeightFogComponent* Fog = It->GetComponent();
        Fog->SetFogDensity(Style.Fog);
        Fog->SetFogInscatteringColor(Style.Mist);
        break;
    }
    for (TActorIterator<APostProcessVolume> It(GetWorld()); It; ++It)
    {
        if (!It->bUnbound)
        {
            continue;
        }
        It->Settings.bOverride_AutoExposureBias = true;
        It->Settings.AutoExposureBias = Style.Exposure;
        It->Settings.bOverride_BloomIntensity = true;
        It->Settings.BloomIntensity = Style.Bloom;
        break;
    }
    UE_LOG(LogTemp,Display,TEXT("CAL_LIGHT_PRESET %d"),LightingPreset+1);
    switch (LightingPreset)
    {
    case 1: return NSLOCTEXT("Cal","LightB","B · Dia melancólico");
    case 2: return NSLOCTEXT("Cal","LightC","C · Entardecer sombrio");
    default: return NSLOCTEXT("Cal","LightA","A · Tarde costeira");
    }
}

FText ACoastGameMode::CycleVillageLighting()
{
    return ApplyVillageLighting((LightingPreset+1)%UE_ARRAY_COUNT(Looks));
}
