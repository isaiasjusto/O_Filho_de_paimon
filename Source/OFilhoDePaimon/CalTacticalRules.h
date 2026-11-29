#pragma once

#include "CoreMinimal.h"

enum class ECalOrder : uint8 { Move, Slash, Guard, Thrust, Tonic, Execute, Undo, EndTurn };

struct FCalTacticalRules
{
    static constexpr int32 Width = 7;
    static constexpr int32 Depth = 5;
    static constexpr int32 MoveRange = 3;
    static constexpr int32 FullHealth = 42;
    inline static const FIntPoint Invalid{-1,-1};

    int32 Turn = 1;
    int32 Health = FullHealth;
    int32 Spirit = 18;
    int32 EnemyHealth = 18;
    int32 Tonics = 1;
    FIntPoint Player{1,3};
    FIntPoint Enemy{5,2};
    TArray<FIntPoint> PlannedPath;
    TOptional<ECalOrder> PlannedAction;
    bool bMoved = false;
    bool bActed = false;
    bool bGuard = false;

    bool ValidCell(FIntPoint Cell) const;
    bool Blocked(FIntPoint Cell) const;
    int32 Elevation(FIntPoint Cell) const;
    static int32 Distance(FIntPoint A, FIntPoint B);
    TArray<FIntPoint> Path(FIntPoint Start, FIntPoint Goal, FIntPoint Occupied, int32 Range) const;
    FIntPoint PlannedPosition() const;
    bool QueueMove(FIntPoint Destination);
    bool QueueAction(ECalOrder Action);
    bool Undo();
    bool CanMove(FIntPoint Destination) const;
    int32 Damage(ECalOrder Action) const;
    bool ExecuteAction();
    void NextTurn();
    bool Finished() const { return Health <= 0 || EnemyHealth <= 0; }
};
