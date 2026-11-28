#include "CoastGameMode.h"
#include "CoastCharacter.h"

ACoastGameMode::ACoastGameMode()
{
    DefaultPawnClass = ACoastCharacter::StaticClass();
}
