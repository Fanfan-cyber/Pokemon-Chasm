module TerrainUtility
  def formatted_terrain_id(terrain_id); terrain_id.to_s.downcase.to_sym; end
  def terrain_class_name(terrain_id); "PokeBattle_Battle::Terrain_#{terrain_id}"; end

  def terrain_id_valid?(terrain_id); Object.const_defined?(terrain_class_name(formatted_terrain_id(terrain_id))); end
  def duration_valid?(duration); duration > 0 || duration == -1; end
  def duration_infinite?(duration); duration == PokeBattle_Battle::Terrain::INFINITE_TERRAIN_DURATION; end
end

class PokeBattle_Battle::Terrain
  include TerrainUtility

  attr_reader :id, :duration

  DEFAULT_TERRAIN_DURATION = 5
  INFINITE_TERRAIN_DURATION = -1

  def infinite?; @duration == PokeBattle_Battle::Terrain::INFINITE_TERRAIN_DURATION; end
end

class PokeBattle_Battle
  include TerrainUtility

  attr_reader :stacked_terrains # array，场地层
  attr_reader :current_terrain  # object，当前场地

  # 初始化场地，在battle的initialize里调用
  def initialize_terrain
    @stacked_terrains = []
    @current_terrain = nil
  end

  # 初始化默认场地，在pbStartBattleCore里调用，在Weather announcement之后
  def initialize_default_terrain
    # 开启默认场地的逻辑
    #set_default_terrain
    #apply_terrain_effect(:begin_battle)
  end

  def has_terrain?; @stacked_terrains.any?; end
  def create_current_terrain?(terrain_id); terrain_id == @current_terrain&.id; end
  def terrain_infinite?; @current_terrain&.infinite?; end

  # 开启一个新的场地，duration为-1时为持续时间无限，即为永久场地
  def create_new_terrain(terrain_id, duration = PokeBattle_Battle::Terrain::DEFAULT_TERRAIN_DURATION, transfer: false)
    # 检查duration
    return unless duration_valid?(duration)
    # 检查terrain_id
    formatted_terrain_id = formatted_terrain_id(terrain_id)
    terrain_class_name = terrain_class_name(formatted_terrain_id)
    return unless Object.const_defined?(terrain_class_name)

    if has_terrain? && create_current_terrain?(formatted_terrain_id) # 已经存在场地，且新场地与当前场地相同时
      return if terrain_infinite? # 当前持续时间无限时，直接返回
      # 当前持续时间更大时，直接返回
      # 当前持续时间更小时，同步为新持续时间
      if duration_infinite?(duration) # try to create a infinite terrain
      
        remove_terrain(remove_all: true) # remove all terrains from terrain layers, except base
        add_terrain(@current_terrain) # add terrain to terrain layers
        set_terrain_duration(duration)
        pbDisplay(_INTL("The terrain will exist forever!")) if PokeBattle_Battle::Terrain::ANNOUNCE_TERRAN_DURATION_INFINITE
        #echoln("[Terrain set] #{terrain_name} was set! [#{stacked_terrains_stat}]")
      else
        add_terrain_duration([duration, PokeBattle_Battle::Terrain::TERRAN_DURATION_EXPANDED].min) # expand terrain duration
        pbDisplay(_INTL("The terrain has already existed!")) if PokeBattle_Battle::Terrain::ANNOUNCE_TERRAN_EXISTED
        pbDisplay(_INTL("Its duration expanded to {1}!", terrain_duration)) if PokeBattle_Battle::Terrain::ANNOUNCE_TERRAN_DURATION_EXPAND
      end
      return # return nil because actually it didn't create a new terrain
    end

    # create new terrain
    return unless can_create_terrain?(formatted_terrain_id)

    end_current_terrain
    remove_terrain(-1) if transfer # transfer to another terrain, remove the current one

    new_terrain = Object.const_get(terrain_class_name).new(self, duration) # create the new terrain
    removed_terrain = remove_same_terrain(new_terrain, duration) # remove the same terrain

    # add the new terrain to terrain layers
    add_terrain(new_terrain)
    set_current_terrain(new_terrain)
    add_terrain_duration(removed_terrain.duration) if removed_terrain # add duration of the removed terrain 
    start_new_terrain
    new_terrain # return the new terrain
  end

  # 开启场地
  def terrain_set(terrain_id)
    
  end
  
  # 结束场地
  def terrain_break
    
  end

  # 转换场地
  def terrain_transfer(terrain_id)
    
  end
end



class PokeBattle_Battle
  def set_test_terrain(test_terrain = :misty, duration = 10)
    create_new_terrain(test_terrain, duration)
  end

  def set_default_terrain
    if debugControl
      set_test_terrain
    elsif default_terrain
      terrain = create_new_terrain(default_terrain[0], default_terrain[1])
      clear_default_terrain # clear $terrain
      terrain
    elsif TA.get(:inversebattle)
      create_new_terrain(:inverse, PokeBattle_Battle::Terrain::INFINITE_TERRAN_DURATION)
    elsif PokeBattle_Battle::Terrain::ACTIVATE_VARIETY_TERRAN_SETTING
      apply_variety_terrain_setting
    end
  end

  def apply_variety_terrain_setting
    duration = PokeBattle_Battle::Terrain::INFINITE_TERRAN_DURATION
    trainer_battle = trainerBattle?
    if trainer_battle && (terrains = suitable_trainer_terrains).any?
      return create_new_terrain(terrains.sample, duration)
    end
    if (terrains = suitable_map_terrains).any?
      return create_new_terrain(terrains.sample, duration)
    end
    return unless PokeBattle_Battle::Terrain::OPPOSING_ADVANTAGEOUS_TYPE_TERRAN
    apply_type_based_terrain
  end

  def suitable_trainer_terrains
    valid_terrains = []
    opponent_names = @opponent.map(&:name)
    all_terrains_data.each do |terrain, data|
      next unless data[:trainer_name] && (data[:trainer_name] & opponent_names).any?
      valid_terrains << terrain
    end
    valid_terrains
  end

  def suitable_map_terrains
    valid_terrains = []
    current_map_id = $game_map.map_id
    all_terrains_data.each do |terrain, data|
      next unless data[:map_id] && data[:map_id].include?(current_map_id)
      valid_terrains << terrain
    end
    valid_terrains
  end

  def apply_type_based_terrain(duration = PokeBattle_Battle::Terrain::INFINITE_TERRAN_DURATION)
    opposing_advantageous_types = party2_able_pkmn_types.most_elements
    type_terrains = []
    all_terrains_data.each do |terrain, data|
      next unless data[:edge_type] && (data[:edge_type] & opposing_advantageous_types).any?
      type_terrains << terrain
    end
    type_terrains = all_terrains if type_terrains.empty?
    create_new_terrain(type_terrains.sample, duration)
  end

  def remove_same_terrain(terrain, duration = PokeBattle_Battle::Terrain::INFINITE_TERRAN_DURATION)
    return unless has_terrain?
    removed_terrain = nil
    if duration_infinite?(duration)
      remove_terrain(remove_all: true) # remove all terrains from terrain layers, except base
    else
      removed_terrain = remove_terrain(terrain: terrain, ignore_infinite: false) # remove the same terrain in terrain layers
    end
    removed_terrain # return the removed terrain
  end

  def start_new_terrain
    return unless has_terrain?
    set_terrainback
    terrain_announcement(:start)
    #echoln("[Terrain set] #{terrain_name} was set! [#{stacked_terrains_stat}]")

    terrain_set_effect
  end

  def end_current_terrain
    return unless has_terrain?
    terrain_announcement(:end)

    terrain_end_effect
  end

  def terrain_set_effect
    apply_terrain_effect(:set_terrain_battle)
    eachBattler { |battler| apply_terrain_effect(:set_terrain_battler_universal, battler) }
    eachBattler { |battler| apply_terrain_effect(:set_terrain_battler, battler) }
  end

  def terrain_end_effect
    apply_terrain_effect(:end_terrain_battle)
    eachBattler { |battler| apply_terrain_effect(:end_terrain_battler_universal, battler) }
    eachBattler { |battler| apply_terrain_effect(:end_terrain_battler, battler) }
  end

  def end_of_round_terrain_process
    return unless has_terrain?

    apply_terrain_effect(:EOR_terrain_battle)
    eachBattler do |battler|
      apply_terrain_effect(:EOR_terrain_battler, battler)
      return if battler.owner_side_all_fainted? # end of battle
    end

    terrain_duration_countdown
    remove_terrain # remove expired terrains

    end_terrain_process
  end

  def end_terrain_process
    if has_terrain?
      if top_terrain_unchanged?
        terrain_announcement(:continue)
      else
        end_current_terrain
        set_top_terrain
      end
    else
      end_current_terrain
      set_base_terrain
    end
  end

  def set_base_terrain
    set_current_terrain(base_terrain)
    set_terrainback
    #echoln("[Terrain set] #{terrain_name} was set! [#{stacked_terrains_stat}]")
  end

  def set_top_terrain
    set_current_terrain(top_terrain)
    set_terrainback
    terrain_announcement(:start)
    #echoln("[Terrain set] #{terrain_name} was set! [#{stacked_terrains_stat}]") if has_terrain?

    terrain_set_effect
  end

  def remove_current_terrain # unused
    return unless can_remove_terrain?
    remove_terrain(-1)
    end_terrain_process
  end

  def can_remove_terrain?
    return false unless has_terrain?
    return true
  end

  def transfer_current_terrain(terrain_id, duration = PokeBattle_Battle::Terrain::INFINITE_TERRAN_DURATION) # unused
    return unless has_terrain?
    return unless can_create_terrain?(terrain_id)
    create_new_terrain(terrain_id, duration, transfer: true)
  end

  def can_create_terrain?(terrain_id) # to-do: expand this method
    return true unless has_terrain?
    creatable_terrain = @current_terrain.creatable_terrain
    return true if creatable_terrain.empty?
    return creatable_terrain.include?(terrain_id)
  end

  def remove_terrain(terrain: nil, ignore_infinite: true, remove_all: false)
    return unless has_terrain?

    if terrain.is_a?(Integer)
      return @stacked_terrains.delete_at(terrain)
    elsif terrain.is_a?(PokeBattle_Battle::Terrain)
      if ignore_infinite
        return @stacked_terrains.delete(terrain)
      else
        removed_terrain = nil
        @stacked_terrains.delete_if do |f|
          if !f.infinite? && f == terrain
            removed_terrain = f
            true
          end
        end
        return removed_terrain
      end
    else
      if remove_all
        @stacked_terrains.keep_if(&:is_base?)
        #echoln("[Terrain remove] All terrains were removed!")
      else
        @stacked_terrains.delete_if(&:end?)
=begin
        unless has_terrain?
          echoln("[Terrain remove] All ended terrains were removed!")
        else
          echoln("[Terrain remove] All ended terrains were removed! [#{stacked_terrains_stat}]")
        end
=end
      end
    end
  end

  def terrain_announcement(type)
    message = @current_terrain.terrain_announcement[type]
    case type
    when :start
      pbDisplay(message) if message && !message.empty?
      if terrain_infinite?
        pbDisplay(_INTL("The terrain will exist forever!")) if PokeBattle_Battle::Terrain::ANNOUNCE_TERRAN_DURATION_INFINITE
      else
        pbDisplay(_INTL("The terrain will last for {1} more turns!", terrain_duration)) if PokeBattle_Battle::Terrain::ANNOUNCE_TERRAN_DURATION
      end
    when :continue
      message = @current_terrain.terrain_announcement[:start] if !message || message.empty?
      pbDisplay(message) if message && !message.empty?
      pbDisplay(_INTL("The terrain will last for {1} more turns!", terrain_duration)) if !terrain_infinite? && PokeBattle_Battle::Terrain::ANNOUNCE_TERRAN_DURATION
    when :end
      pbDisplay(message) if message && !message.empty?
    end
  end

  def apply_terrain_effect(key, *args, apply_all: false)
    @stacked_terrains.each do |terrain|
      next if terrain == @current_terrain # remove top terrain, same terrain only trigger once
      next if PokeBattle_Battle::Terrain::PARADOX_KEYS.include?(key) # only top terrain will trigger paradox keys
      next unless terrain.always_online.include?(key) || apply_all # always online keys always trigger
      terrain.apply_terrain_effect(key, *args)
    end
    @current_terrain.apply_terrain_effect(key, *args) # top terrain triggers
  end

  def has_base? # unused
    base_terrain&.is_base?
  end

  def top_terrain_unchanged?
    @current_terrain == top_terrain
  end

  # used for checking if a terrain is a specific terrain
  # you can use is_xxx? as well, for example is_electric?
  def is_terrain?(terrain_id)
    @current_terrain.is_terrain?(terrain_id)
  end

  def set_current_terrain(new_terrain)
    @current_terrain = new_terrain
  end

  def add_terrain(new_terrain)
    @stacked_terrains.push(new_terrain)
  end

  def add_terrain_duration(amount = 1)
    @current_terrain.add_duration(amount)
  end

  def reduce_terrain_duration(amount = 1)
    @current_terrain.reduce_duration(amount)
  end

  def set_terrain_duration(amount = PokeBattle_Battle::Terrain::DEFAULT_TERRAN_DURATION)
    @current_terrain.set_duration(amount)
  end

  def terrain_duration_countdown
    @stacked_terrains.each { |terrain| terrain.reduce_duration }
  end

  def set_terrainback
    @scene.set_terrainback(has_terrain?)
  end

  def terrain_id
    @current_terrain.id
  end

  def terrain_name
    @current_terrain.name
  end

  def terrain_duration
    @current_terrain.duration
  end

  def base_terrain
    @stacked_terrains[0]
  end

  def top_terrain
    @stacked_terrains[-1]
  end

  def stacked_terrains_name # unused
    @stacked_terrains.map(&:name)[1..-1].join(", ")
  end

  def stacked_terrains_stat
    @stacked_terrains.map { |terrain| [terrain.name, terrain.duration] }[1..-1].join(", ")
  end

  def get_tailwind_duration(orig_turn = 4, user = nil)
    new_turn = applyEffectDurationModifiers(orig_turn, user)
    ret = apply_terrain_effect(:tailwind_duration, new_turn, user)
    new_turn += ret if ret
    new_turn
  end
end

class PokeBattle_Battler
  def ground?(checkingForAI = false)
    return false if airborne?(checkingForAI)
    return false if semiInvulnerable_air?
    return true
  end

  def underground?
    return true if semiInvulnerable_underground?
    return false
  end

  def underunderwater?
    return true if semiInvulnerable_underwater?
    return false
  end

  def semiInvulnerable_air? # same as inTwoTurnSkyAttack?
    return inTwoTurnAttack?("TwoTurnAttackInvulnerableInSky",
    "TwoTurnAttackInvulnerableInSkyNumbTarget",
    "TwoTurnAttackInvulnerableInSkyRecoilQuarterOfDamageDealt")
  end

  def semiInvulnerable_underground?
    return inTwoTurnAttack?("TwoTurnAttackInvulnerableUnderground")
  end

  def semiInvulnerable_underwater?
    return inTwoTurnAttack?("TwoTurnAttackInvulnerableUnderwater")
  end
end

class PokeBattle_Scene
  def set_terrainback(set_backdrop = false)
    unless set_backdrop
      @sprites["battle_bg"].setBitmap(@original_battleBG)
      @sprites["base_0"].setBitmap(@original_playerBase)
      @sprites["base_1"].setBitmap(@original_enemyBase)
    else
      terrain_id = @battle.terrain_id
      root = "Graphics/Terrainbacks"
      battle_bg  = "#{root}/#{terrain_id}_battlebg.png"
      playerbase = "#{root}/#{terrain_id}_playerbase.png"
      enemybase  = "#{root}/#{terrain_id}_enemybase.png"
      @sprites["battle_bg"].setBitmap(battle_bg) if FileTest.exist?(battle_bg)
      @sprites["base_0"].setBitmap(playerbase) if FileTest.exist?(playerbase)
      @sprites["base_1"].setBitmap(enemybase) if FileTest.exist?(enemybase)
    end
  end
end

def set_terrain(new_terrain = nil, duration = PokeBattle_Battle::Terrain::INFINITE_TERRAN_DURATION) # used for event
  $terrain = [new_terrain, duration]
end

def default_terrain
  $terrain
end

def clear_default_terrain
  $terrain = nil
end

def all_terrains_data
  PokeBattle_Battle::Terrain.terrain_data
end

def all_terrains
  PokeBattle_Battle::Terrain.terrain_data.keys
end