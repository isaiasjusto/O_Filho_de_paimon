#pragma once

#include "GameFramework/Character.h"
#include "InputActionValue.h"
#include "CoastCharacter.generated.h"

class ACalResident;
class UDataTable;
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
    bool HasDialogue() const { return Dialogue.IsValidIndex(DialoguePage); }
    FString GetDialogueLine() const;
    const FText& GetDialogueSpeaker() const { return DialogueSpeaker; }
    const FText& GetDialogueOccupation() const { return DialogueOccupation; }
    int32 GetDialogueVisibleCharacters() const;
    void ApplyOrbitInput(FVector2D Axis, float DeltaSeconds, bool bMouse);
    float GetOrbitYaw() const;
    bool HasCameraObstruction() const;
    void SetFootstepSounds(class USoundBase* Stone, class USoundBase* Wood);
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
    friend class ACoastGameMode;
    void CreateInput();
    void SetOrbitPreset(float Pitch, float Yaw, float Arm);
    void UpdateOrbit(float DeltaSeconds);
    void MouseOrbit(const FInputActionValue& Value);
    void StickOrbit(const FInputActionValue& Value);
    void OrbitZoom(const FInputActionValue& Value);
    void ResetOrbit();
    void StartMouseOrbit() { bMouseOrbit = true; }
    void StopMouseOrbit() { bMouseOrbit = false; }
    void IncreaseSensitivity();
    void DecreaseSensitivity();
    void ChangeSensitivity(float Delta);
    void CloseDialogue();
    void CycleLighting();
    bool TryResidentInteraction();
    ACalResident* NearbyResident() const;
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

    UPROPERTY()
    TObjectPtr<UInputAction> MouseLookAction;
    UPROPERTY()
    TObjectPtr<UInputAction> StickLookAction;
    UPROPERTY()
    TObjectPtr<UInputAction> OrbitHoldAction;
    UPROPERTY()
    TObjectPtr<UInputAction> ZoomAction;
    UPROPERTY()
    TObjectPtr<UInputAction> ResetAction;
    UPROPERTY()
    TObjectPtr<UInputAction> SensitivityUpAction;
    UPROPERTY()
    TObjectPtr<UInputAction> SensitivityDownAction;
    UPROPERTY()
    TObjectPtr<UInputAction> CloseDialogueAction;
    UPROPERTY()
    TObjectPtr<UInputAction> LightingAction;
    UPROPERTY()
    TObjectPtr<UDataTable> ResidentDialogues;
    UPROPERTY()
    TObjectPtr<class USoundBase> StoneStep;
    UPROPERTY()
    TObjectPtr<class USoundBase> WoodStep;

    TWeakObjectPtr<ACalResident> TalkingResident;
    TArray<FText> Dialogue;
    FText DialogueSpeaker;
    FText DialogueOccupation;
    int32 DialoguePage = 0;
    double DialogueSince = 0.0;
    FVector TravelHeading = FVector::ForwardVector;
    FRotator OrbitTarget = FRotator(-18,70,0);
    float OrbitArmTarget = 1130.0f;
    float OrbitSensitivity = 1.0f;
    bool bHasTravelHeading = false;
    bool bMouseOrbit = false;
    float FootstepTravel = 0.0f;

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
