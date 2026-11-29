#include "CalOrbitArm.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "Materials/MaterialParameterCollection.h"
#include "Materials/MaterialParameterCollectionInstance.h"

void UCalOrbitArm::BeginPlay()
{
    Super::BeginPlay();
    CutawayParameters = LoadObject<UMaterialParameterCollection>(nullptr,
        TEXT("/Game/BecoDaCal/Materials/MPC_CalOcclusion.MPC_CalOcclusion"));
}

void UCalOrbitArm::UpdateCutaway(const FVector& Contact,bool bObstructed,float DeltaTime)
{
    UWorld* World=GetWorld();
    const APlayerController* Player=World ? World->GetFirstPlayerController() : nullptr;
    if (!CutawayParameters || !Player)
    {
        return;
    }
    const bool bActive=Player->GetViewTarget()==GetOwner() && bObstructed;
    const float NextRadius=FMath::FInterpTo(CutRadius,bActive ? 138.0f : 0.0f,DeltaTime,bActive ? 16.0f : 10.0f);
    if (bActive)
    {
        CutCenter = CutRadius<6.0f || FVector::DistSquared(CutCenter,Contact)>FMath::Square(165.0)
            ? Contact : FMath::VInterpTo(CutCenter,Contact,DeltaTime,17.0f);
    }
    if (bActive || CutRadius>0)
    {
        const bool bNewCut = CutRadius <= .7f && NextRadius > .7f;
        CutRadius=NextRadius<.7f ? 0.0f : NextRadius;
        auto* Instance=World->GetParameterCollectionInstance(CutawayParameters);
        if (Instance && Instance->SetVectorParameterValue(TEXT("Cutaway"),
            FLinearColor(CutCenter.X,CutCenter.Y,CutCenter.Z,CutRadius)) && bNewCut)
        {
            UE_LOG(LogTemp,Verbose,TEXT("CAL_CUTAWAY contact=%s"),*CutCenter.ToCompactString());
        }
    }
}

FVector UCalOrbitArm::BlendLocations(const FVector& Desired, const FVector& Hit, bool bBlocked, float DeltaTime)
{
    const FVector Pivot = GetComponentLocation() + TargetOffset;
    const FVector Ray = Desired - Pivot;
    if (Ray.IsNearlyZero())
    {
        return Desired;
    }
    FVector Contact=Hit;
    bool bCutaway=bBlocked;
    float SafeFraction = bBlocked
        ? FMath::Clamp(FVector::DotProduct(Hit-Pivot,Ray)/Ray.SizeSquared(),0.0,1.0) : 1.0f;
    if (const UWorld* World=GetWorld())
    {
        FHitResult BodyHit;
        FCollisionQueryParams Query(SCENE_QUERY_STAT(CalBodyVisibility),false,GetOwner());
        const FVector Focus=GetComponentLocation()+FVector(0,0,31);
        if (World->SweepSingleByChannel(BodyHit,Focus,Desired,FQuat::Identity,ProbeChannel,
            FCollisionShape::MakeSphere(6.0f),Query) && !BodyHit.bStartPenetrating)
        {
            SafeFraction=FMath::Min(SafeFraction,FMath::Max(0.0f,BodyHit.Time-.025f));
            Contact=BodyHit.ImpactPoint;
            bCutaway=true;
        }
    }
    UpdateCutaway(Contact,bCutaway,DeltaTime);
    ClearFraction=FMath::Min(FMath::FInterpTo(ClearFraction,SafeFraction,DeltaTime,8.0f),SafeFraction);
    return Pivot + Ray * ClearFraction;
}
