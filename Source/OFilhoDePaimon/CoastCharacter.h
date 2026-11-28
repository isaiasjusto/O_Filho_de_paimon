#pragma once

#include "GameFramework/Character.h"
#include "InputActionValue.h"
#include "CoastCharacter.generated.h"

class UCameraComponent;
class UInputAction;
class UInputMappingContext;
class UPaperFlipbook;
class UPaperFlipbookComponent;
class USpringArmComponent;

UENUM(BlueprintType)
enum class ECoastFacing : uint8 { South, North, West, East };

USTRUCT(BlueprintType)
struct FCoastDirectionArt
{
    GENERATED_BODY()

    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    TObjectPtr<UPaperFlipbook> Idle;

    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    TObjectPtr<UPaperFlipbook> Walk;

    UPROPERTY(EditAnywhere, BlueprintReadOnly)
    TObjectPtr<UPaperFlipbook> Run;
};

UCLASS()
class OFILHODEPAIMON_API ACoastCharacter : public ACharacter
{
    GENERATED_BODY()

public:
    ACoastCharacter();
    void ConfigureHarborCamera();
    void EnableVillage();
    bool TryVillageInteraction();
    FText GetVillagePrompt() const;
    virtual void Tick(float DeltaSeconds) override;
    virtual void PawnClientRestart() override;
    virtual void UnPossessed() override;
    virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;

protected:
    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Coast|Camera")
    TObjectPtr<USpringArmComponent> CameraBoom;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Coast|Camera")
    TObjectPtr<UCameraComponent> Camera;

    UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Coast|Art")
    TObjectPtr<UPaperFlipbookComponent> Figure;

    UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Coast|Art")
    TMap<ECoastFacing, FCoastDirectionArt> DirectionArt;

    UPROPERTY(EditDefaultsOnly, Category = "Coast|Walk", meta = (ClampMin = "1.0"))
    float WalkStrideCentimeters = 105.0f;

    UPROPERTY(EditDefaultsOnly, Category = "Coast|Walk", meta = (ClampMin = "1.0"))
    float RunStrideCentimeters = 154.0f;

    UFUNCTION(BlueprintImplementableEvent, Category = "Coast|Interaction")
    void OnInteract();

private:
    void CreateInput();
    void Interact();
    const AActor* FindVillageMarker(FName Tag) const;
    const AActor* NearbyVillageMarker() const;
    void ConfigureRoomCamera();
    void Move(const FInputActionValue& Value);
    void StartRun();
    void StopRun();

    UPROPERTY()
    TObjectPtr<UInputMappingContext> InputContext;

    UPROPERTY()
    TObjectPtr<UInputAction> MoveAction;

    UPROPERTY()
    TObjectPtr<UInputAction> RunAction;

    UPROPERTY()
    TObjectPtr<UInputAction> InteractAction;

    ECoastFacing Facing = ECoastFacing::South;
    FVector LastLocation = FVector::ZeroVector;
    float StridePhase = 0.0f;
    float IdleTime = 0.0f;
    bool bHasLastLocation = false;
    bool bRunRequested = false;
    bool bVillageEnabled = false;
    bool bInsideTavern = false;
    double FlavorUntil = 0.0;
    FText FlavorText;
    TMap<FName, TWeakObjectPtr<AActor>> VillageMarkers;
};
