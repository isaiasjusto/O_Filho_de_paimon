#pragma once

#include "GameFramework/Actor.h"
#include "CalResident.generated.h"

class UPaperFlipbook;
class UPaperFlipbookComponent;

UCLASS()
class OFILHODEPAIMON_API ACalResident : public AActor
{
    GENERATED_BODY()

public:
    ACalResident();
    virtual void Tick(float DeltaSeconds) override;
    virtual void BeginPlay() override;

private:
    UPROPERTY(VisibleAnywhere)
    TObjectPtr<UPaperFlipbookComponent> Figure;

    UPROPERTY(EditInstanceOnly, Category = "Beco")
    TObjectPtr<UPaperFlipbook> Idle;

    UPROPERTY(EditInstanceOnly, Category = "Beco")
    TObjectPtr<UPaperFlipbook> Walk;

    UPROPERTY(EditInstanceOnly, Category = "Beco")
    FVector RouteOffset = FVector::ZeroVector;

    UPROPERTY(EditInstanceOnly, Category = "Beco")
    bool bCompanion = false;

    UPROPERTY(EditInstanceOnly, Category = "Beco")
    float FigureScale = 1.0f;

    FVector Home = FVector::ZeroVector;
    float Pause = 0.0f;
    float Phase = 0.0f;
    bool bReturning = false;
    bool bCameraFacingRight = true;
};
