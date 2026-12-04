# Warudo 설정 이전

이 스냅샷은 Warudo **0.15.1**의 저장된 씬을 기준으로 합니다. 카메라와 조명, 캐릭터와 트래커의 설정, iFacialMocap 얼굴 추적, Leap Motion 손 추적, Launchpad 연동을 포함합니다.

## 새 PC에서 복원

1. Windows에 Warudo와 사용하는 Leap Motion 드라이버를 설치합니다. Warudo에서 **Menu → Open data folder**로 `StreamingAssets` 경로를 확인한 뒤 Warudo를 종료합니다.
2. 이 저장소 루트에서 실행합니다. 일반 Steam 경로에 쓰기 권한이 필요하면 관리자 PowerShell에서 실행합니다. 대상 경로를 먼저 확인하려면 끝에 `-WhatIf`를 붙입니다.

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\warudo\Restore-Warudo.ps1 -WarudoDataDirectory 'C:\path\to\Warudo_Data\StreamingAssets'
   ```

3. Warudo를 실행해 **Menu → Open scene**에서 `StreamEnvironment`를 엽니다. 사용할 모델을 별도로 `StreamingAssets\Characters`에 복사하고 **Character 1 → Source**에서 선택합니다. 새 PC의 IP 주소와 UDP 포트 **39983**을 iFacialMocap 앱에 입력하고, Leap Motion 트래커의 **Desktop** 모드 및 보정을 확인합니다.
4. Launchpad를 사용하려면 아래의 MIDI API를 실행합니다. 얼굴 추적을 확인한 뒤, Launchpad 패드를 누른 상태에서 손을 움직이고 패드를 떼어 손 추적이 원래 자세로 돌아오는지 확인합니다.

이미 설치된 파일은 내용이 같으면 재사용합니다. 내용이 다른 파일이 있으면 복사 전에 중단하고 충돌 경로를 표시합니다. 씬 파일은 기존 `DefaultScene.json`과 별도 이름으로 설치됩니다.

## 블루프린트

| 파일 | 노드 | 연결 대상 |
| --- | ---: | --- |
| [Face Tracking - iFacialMocap.json](<data/Blueprints/Face Tracking - iFacialMocap.json>) | 57 | Character 1, iFacialMocap Receiver |
| [Pose Tracking - Leap Motion.json](<data/Blueprints/Pose Tracking - Leap Motion.json>) | 23 | Character 1, Leap Motion Tracker, MIDI API Leap Motion Gate |

전체 씬을 열면 두 블루프린트와 에셋 참조가 함께 복원됩니다. 다른 씬에서는 **Blueprints → Import blueprint from file**로 개별 JSON을 가져온 후 해당 씬의 에셋을 연결합니다. 손 추적 블루프린트를 열기 전에 `Playground/MidiApiLeapMotionGate.cs`가 설치되어 있어야 합니다. [Warudo 씬 문서](https://docs.warudo.app/docs/scripting/api/scene) · [블루프린트 문서](https://docs.warudo.app/docs/blueprints/overview)

## Launchpad MIDI API

Windows에서 Node.js 22.15 이상을 설치하고 기존 [stream-utils의 MIDI API](https://github.com/lllllrad/stream-utils/tree/02294116f4cc1bea56928935dd7a5cc4d39ab12b/projects/midi-api)를 실행합니다.

```powershell
git clone https://github.com/lllllrad/stream-utils.git
Set-Location stream-utils
git checkout 02294116f4cc1bea56928935dd7a5cc4d39ab12b
npm ci
npm run build --workspace @stream-utils/midi-api
npm run devices --workspace @stream-utils/midi-api
npm start --workspace @stream-utils/midi-api
```

기본 장치는 `Launchpad MK2`입니다. 새 PC에서 장치명이 달라지면 MIDI API 문서에 따라 `projects/midi-api/config.local.json`의 장치명을 지정합니다. Warudo에서 `MIDI API Leap Motion Gate`가 `http://127.0.0.1:19100/v1/state?consumer=warudo`를 조회합니다. 손이 감지되고 패드를 누를 때 가중치가 올라가며, 패드를 모두 떼거나 API 연결이 끊기면 내려갑니다.

## 비공개 설정까지 복원

공유본에는 모델의 파일명과 메시 경로, 개인 립싱크 프로필을 제외했습니다. 개인 프로필 자리에는 Warudo의 기본 립싱크 프로필을 사용합니다. 원본 모델과 메시 표시 상태, 개인 립싱크를 복원하려면 기존 PC의 다음 파일을 비공개 경로로 옮깁니다.

- `Scenes/DefaultScene.json`
- 원본 씬이 사용하는 `Characters/` 아래 모델과 `LipSyncProfiles/` 아래 개인 프로필

위 폴더 구조를 그대로 유지하고, 같은 명령에 `-PrivateSourceDataDirectory 'D:\private\Warudo'`를 추가합니다. 그 폴더는 옮긴 `Scenes`, `Characters`, `LipSyncProfiles`의 상위 경로입니다. 이 옵션은 비공개 파일을 Warudo 데이터 폴더에 복사하고 `StreamEnvironment.private` 씬에 원래 모델과 프로필을 연결합니다. 모델, 썸네일, 개인 프로필이 포함된 원본 데이터는 비공개로 보관합니다.
