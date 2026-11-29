#pragma once
#include "CalTacticalRules.h"
#include "GameFramework/Actor.h"
#include "CalTacticalTrial.generated.h"

class ACoastCharacter;
class APlayerController;
class UMaterialInstanceDynamic;
class UStaticMeshComponent;

UCLASS()
class OFILHODEPAIMON_API ACalTacticalTrial : public AActor
{
    GENERATED_BODY()
public:
    ACalTacticalTrial();
    void Start(ACoastCharacter& Character);
    virtual void Tick(float DeltaSeconds) override;
    TArray<FText> GetCommands() const;
    FString GetStatus() const;
    FString GetNotice() const { return Notice; }
    int32 GetMenuIndex() const { return MenuIndex; }
    void SelectCommand(int32 Index);

private:
    enum class EPhase : uint8 { Select, Commands, MovingCursor, Move, PlayerAction, EnemyWalk, EnemyAttack };
    FVector CellLocation(FIntPoint Cell) const;
    void RefreshTiles();
    void BeginMove(bool bEnemy);
    void FinishPlayerAction();
    void EndTurn();
    void FinishEnemyTurn();
    void TryConfirm();
    void Audit();
    void Exit();

    UPROPERTY() TObjectPtr<ACoastCharacter> Pawn;
    UPROPERTY() TObjectPtr<APlayerController> Controller;
    UPROPERTY() TObjectPtr<USceneComponent> EnemyBody;
    UPROPERTY() TArray<TObjectPtr<UMaterialInstanceDynamic>> Tiles;
    FCalTacticalRules Rules;
    FIntPoint Cursor{1,3};
    EPhase Phase = EPhase::Select;
    TArray<FIntPoint> Travel;
    FVector SegmentStart = FVector::ZeroVector;
    FVector ReturnSpot = FVector::ZeroVector;
    float PhaseTime = 0;
    int32 MenuIndex = 0;
    int32 TravelIndex = 0;
    bool bAudit = false;
    int32 AuditTickCount = 0;
    FString AuditFolder;
    FString Notice;
};
