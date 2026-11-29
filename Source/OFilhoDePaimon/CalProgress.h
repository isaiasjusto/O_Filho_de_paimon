#pragma once
#include "GameFramework/SaveGame.h"
#include "CalProgress.generated.h"

USTRUCT()
struct FCalProgress
{
    GENERATED_BODY()

    UPROPERTY() TSet<FName> Journal;
    UPROPERTY() TMap<FName, int32> Inventory = {{TEXT("Tonico"), 1}};
    UPROPERTY() TMap<FName, FName> Equipment = {{TEXT("Arma"), TEXT("EspadaDeFerro")}};
    UPROPERTY() int32 Level = 1;
    UPROPERTY() int32 Experience = 0;
    UPROPERTY() int32 Health = 42;
    UPROPERTY() int32 Spirit = 18;
};

UCLASS()
class OFILHODEPAIMON_API UCalProgressSave : public USaveGame
{
    GENERATED_BODY()

public:
    static UCalProgressSave* ReadLatest(FName Map, const FString& Profile);
    bool Write(const FString& Profile);

    UPROPERTY() int32 Version = 1;
    UPROPERTY() int32 Revision = 0;
    UPROPERTY() FName Map;
    UPROPERTY() FVector Position = FVector::ZeroVector;
    UPROPERTY() bool bInsideTavern = false;
    UPROPERTY() float CameraSensitivity = 1.0f;
    UPROPERTY() int32 RunButton = 0;
    UPROPERTY() FCalProgress Progress;
};
