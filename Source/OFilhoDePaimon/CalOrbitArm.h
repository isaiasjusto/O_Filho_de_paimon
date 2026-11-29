#pragma once

#include "GameFramework/SpringArmComponent.h"
#include "CalOrbitArm.generated.h"

class UMaterialParameterCollection;

UCLASS()
class UCalOrbitArm : public USpringArmComponent
{
    GENERATED_BODY()
protected:
    virtual void BeginPlay() override;
    virtual FVector BlendLocations(const FVector& Desired, const FVector& Hit, bool bBlocked, float DeltaTime) override;
private:
    void UpdateCutaway(const FVector& Contact, bool bObstructed, float DeltaTime);
    UPROPERTY()
    TObjectPtr<UMaterialParameterCollection> CutawayParameters;
    FVector CutCenter = FVector::ZeroVector;
    float CutRadius = 0.0f;
    float ClearFraction = 1.0f;
};
