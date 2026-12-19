-- Server-side adapter. Call from the authoritative match, healing and board services.
local Justice=require(game:GetService('ServerScriptService'):WaitForChild('Tribunal'):WaitForChild('JusticeService'))
local Adapter={}
function Adapter.MatchStarted(matchId,players)
 Justice.StartMatch(matchId,players)
end
function Adapter.MatchEnded(matchId)
 Justice.EndMatch(matchId)
end
function Adapter.HealConfirmed(matchId,transactionId,healer,recipient,actualRestoredHealth)
 if actualRestoredHealth>0 then return Justice.RecordAction(matchId,transactionId,'SharedHeal',healer,recipient) end
 return false
end
function Adapter.ReviveConfirmed(matchId,transactionId,rescuer,recipient)
 return Justice.RecordAction(matchId,transactionId,'SavedAlly',rescuer,recipient)
end
function Adapter.LandedOnJustice(matchId,party,currentPlayer,caseId,onFinished)
 local ok,finished=Justice.Begin(matchId,party,currentPlayer,caseId,false)
 if not ok then return false,finished end
 finished:Once(function(result) onFinished(result) end)
 return true
end
return Adapter
