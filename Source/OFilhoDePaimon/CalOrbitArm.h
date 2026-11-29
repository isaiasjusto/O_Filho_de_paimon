#pragma once

#include "GameFramework/SpringArmComponent.h"
#include "CalOrbitArm.generated.h"

UCLASS()
class UCalOrbitArm : public USpringArmComponent
{
    GENERATED_BODY()
protected:
    virtual FVector BlendLocations(const FVector& Desired, const FVector& Hit, bool bBlocked, float DeltaTime) override;
private:
    float ClearFraction = 1.0f;
};
