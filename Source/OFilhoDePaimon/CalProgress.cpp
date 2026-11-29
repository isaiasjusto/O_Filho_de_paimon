#include "CalProgress.h"
#include "Kismet/GameplayStatics.h"

namespace
{
FString Slot(const FString& Profile, int32 Index)
{
    return FString::Printf(TEXT("SilencioDosSete_%s_%d"), *Profile, Index);
}

bool IsValid(const UCalProgressSave& Save, FName Map)
{
    return Save.Version == 1 && Save.Revision > 0 && Save.Map == Map && !Save.Position.ContainsNaN() &&
        Save.Position.GetAbsMax() < 100000.0 && Save.Progress.Level > 0 && Save.Progress.Health > 0 &&
        Save.Progress.Experience >= 0 && Save.Progress.Spirit >= 0 && FMath::IsFinite(Save.CameraSensitivity);
}
}

UCalProgressSave* UCalProgressSave::ReadLatest(FName Map, const FString& Profile)
{
    UCalProgressSave* Latest = nullptr;
    for (int32 Index = 0; Index < 2; ++Index)
    {
        const FString Name = Slot(Profile, Index);
        if (UGameplayStatics::DoesSaveGameExist(Name, 0))
        {
            UCalProgressSave* Save = Cast<UCalProgressSave>(UGameplayStatics::LoadGameFromSlot(Name, 0));
            if (Save && IsValid(*Save, Map) && (!Latest || Save->Revision > Latest->Revision))
            {
                Latest = Save;
            }
        }
    }
    return Latest;
}

bool UCalProgressSave::Write(const FString& Profile)
{
    const UCalProgressSave* Latest = ReadLatest(Map, Profile);
    Revision = Latest ? Latest->Revision + 1 : 1;
    return IsValid(*this, Map) && UGameplayStatics::SaveGameToSlot(this, Slot(Profile, Revision % 2), 0);
}
