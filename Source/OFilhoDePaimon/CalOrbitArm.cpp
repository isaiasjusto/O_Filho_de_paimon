#include "CalOrbitArm.h"
#include "Engine/World.h"

FVector UCalOrbitArm::BlendLocations(const FVector& Desired, const FVector& Hit, bool bBlocked, float DeltaTime)
{
    const FVector Pivot = GetComponentLocation() + TargetOffset;
    const FVector Ray = Desired - Pivot;
    if (Ray.IsNearlyZero())
    {
        return Desired;
    }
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
        }
    }
    ClearFraction=FMath::Min(FMath::FInterpTo(ClearFraction,SafeFraction,DeltaTime,8.0f),SafeFraction);
    return Pivot + Ray * ClearFraction;
}
