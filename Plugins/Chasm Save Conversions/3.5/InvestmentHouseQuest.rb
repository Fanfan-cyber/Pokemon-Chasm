SaveData.register_conversion(:quest_log_3_5_0) do
  game_version '3.5.0'
  display_title 'Adding the new Investment House quest in Prizca East'
  to_all do |save_data|
      globalSwitches = save_data[:switches]
      globalVariables = save_data[:variables]
      selfSwitches = save_data[:self_switches]
      itemBag = save_data[:bag]

      questLog = save_data[:global_metadata].quests

      questLog.advanceQuest(:QUEST_INVESTMENT_HOUSE) if selfSwitches[[231,1, 'A']]
      questLog.advanceQuest(:QUEST_INVESTMENT_HOUSE) if globalVariables[46] >= 1
      questLog.advanceQuest(:QUEST_INVESTMENT_HOUSE) if globalVariables[46] >= 2
      questLog.completeQuest(:QUEST_INVESTMENT_HOUSE, skipAlert: true) if globalVariables[46] >= 3
  end
end