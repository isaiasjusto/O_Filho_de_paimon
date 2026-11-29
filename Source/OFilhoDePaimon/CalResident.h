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
    FName GetDialogueId() const { return DialogueId; }
    void SetConversing(bool bValue) { bConversing = bValue; }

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

    UPROPERTY(EditInstanceOnly, Category = "Beco")
    FName DialogueId;
    UPROPERTY(EditInstanceOnly, Category = "Beco")
    FLinearColor GarmentTint = FLinearColor::White;
    bool bConversing = false;
    TArray<FVector> RoutePath;
    int32 RoutePathStep = 0;
    bool bPathReturning = false;
    double NextPathCheck = 0.0;
    FVector Home = FVector::ZeroVector;
    float Pause = 0.0f;
    float Phase = 0.0f;
    bool bReturning = false;
    bool bCameraFacingRight = true;
};
