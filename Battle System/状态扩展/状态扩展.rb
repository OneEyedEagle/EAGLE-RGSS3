#==============================================================================
# ■ 状态扩展 by 老鹰（https://github.com/OneEyedEagle/EAGLE-RGSS3）
# ※ 本插件需要放置在【组件-通用方法汇总 by老鹰】之下
#==============================================================================
$imported ||= {}
$imported["EAGLE-StateEX"] = "1.6.4"
#==============================================================================
# - 2026.12.6.16 修复get_states_no_tag方法无效的bug
#==============================================================================
#
# - 由于在默认的 Game_BattlerBase 中，@states 存储了角色当前全部状态的ID，
#    @state_turns 存储了 状态ID到剩余计数 的数据，
#   这导致无法利用状态处理伤害，只能依靠回合结束时的自动回复来处理中毒。
#
# - 本插件新增了全新的状态对象，与默认状态独立处理，
#   不仅兼容默认状态的功能，还可以编写伤害公式进行伤害处理。
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
# ● 什么是 状态对象（Data_StateEX）
#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
#
#  1. 状态对象 是本插件新增的，有 更多种自动减少时机 与 伤害计算 等功能的状态。
#
#  2. 为了最大限度保证兼容性，状态对象 与 默认状态 互相独立存在，互不冲突。
#     你可以通过设置下面的常量自由决定是否要用 状态对象 覆盖 默认状态 。
#
#------------------------------------------------
# 【设置：是否禁用默认状态】
#
FLAG_NO_RGSS3_STATE = true 
#
#  若设置为 true ，则不再使用 默认状态，仅使用 状态对象。
#
#    1) 默认系统中的全部 附加状态 都将改为附加 状态对象。
#
#    2) 对于 事件-附加状态，其 来源战斗者 为空，请不要在伤害计算公式中使用 a 。
#
#  若设置为 false ，则 默认状态 和 状态对象 互相独立存在。
#
#    1) 默认系统中的全部 附加状态 仍然附加 默认状态。
#
#    2) 请自行调用 .add_state_ex 方法来附加 状态对象。
#
#       例如，在技能公式中填写 b.add_state_ex(2,a) 
#         便会给目标b附加一个2号状态，其来源为 a 。
#         在2号状态的数据库备注栏里写 <timing 1>a.atk</timing>，
#         那么 b 行动结束时会受到一次 a的当前攻击力 的真实伤害。
#
#    3) 对于 事件-附加状态，其附加的依然是默认状态。
#
#------------------------------------------------
# 【帮助：战斗者Battler的可使用方法】
#
#
#  1. 是否附加了一个以上（或一层以上）的指定id的 默认状态 或 状态对象：
#
#     .state?(state_id) 
#
#  2. 附加 1 个状态对象：
#
#     .add_state_ex(state_id, battler_from=nil, count=nil, ps={})
#
#       其中 state_id 为数据库-状态的ID。
#
#       其中 battler_from 为该状态的来源战斗者。
#          在伤害公式中编写时，可写为技能使用者 a 。
#          在编写状态的伤害计算时，可以用来调用状态来源的八维属性。
#
#       其中 count 为计数，每次行动结束/回合结束时 -1 ，计数为0时该状态自动解除。
#           （注意：状态最大层数=0时，每次附加状态都将独立出一个新的，并各自计数。）
#          如果传入 nil，则取 数据库-状态 中的预设回合数。
#
#       其中 ps 为后续扩展用Hash。
#
#     附加 1 个默认RGSS状态：
#
#     .add_state(state_id) 
#
#       其中 state_id 为数据库-状态的ID。
#
#  3. 解除 v 个或 v 层指定ID的状态对象：
#
#     .remove_state_ex(state_id, v=nil)
#
#       其中 state_id 为数据库-状态的ID。
#
#       其中 v 为解除的数量，nil 将解除全部该ID的状态对象；
#        （对于可叠加的状态）v 为解除的层数，nil 将解除该ID的状态对象的全部层数。
#
#     解除 v 层指定ID的RGSS状态：
#
#     .reduce_state_level(state_id, v) 
#
#     解除全部指定ID的RGSS状态：
#
#     .remove_state(state_id)
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
# ● 新增功能一览
#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
#
#  如果标题后备注【RGSS状态和状态对象】，代表 默认状态 和 状态对象 均生效。
#
#  如果标题后备注【仅状态对象】，代表仅对 状态对象 生效。
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 死亡也保留的状态                            【RGSS状态和状态对象】
#
#-----------------设置方式-----------------
#
# - 在 数据库-状态 的备注中填写：
#
#      <死亡保留>  或  <reserve when die>
#
#   则在角色死亡时，该状态将不会被清除。
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 状态锁血                                    【RGSS状态和状态对象】
#
# - 当角色有状态时，HP不会低于指定值，且触发时将自动打开开关。
#
#-----------------设置方式-----------------
#
# - 在 数据库-状态 的备注中填写：
#
#      <锁血 值 开关ID>  或  <hp lock 值 开关ID>
#
#   其中 值 为锁血的数值，若带有 % 符号，则会作为百分比值。
#   其中 开关ID 为 事件-开关操作 中的对应开关，当触发锁血时，将会自动打开该开关。
#
#     如 <锁血 1 2> 代表HP到1点时将不再下降，且打开2号开关。
#
#     如 <锁血 50% 1> 代表HP到一半时将不再下降，且打开1号开关。
#
#   同时，可以在 敌群-事件页 中设置开关开启时触发的事件，来制作BOSS的多阶段演出。
#
# - 注意：
#
#     触发锁血后，状态不会自动移除，请自行移除状态，确保战斗正常进行。
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 状态的最大叠加层数                           【RGSS状态和状态对象】
#
# - 在默认系统中，状态同时只能存在一个，再次附加除了刷新计数，没有其他收益。
#   本插件尝试设计了允许叠层的状态特性。
#
#-----------------设置方式-----------------
#
# - 在 数据库-状态 的备注中填写：
# 
#      <层数 数字> 或 <level 数字>
#
#   其中 数字 为 正整数，为该状态最多可被添加的层数。
#
#------------------注 意-------------------
#
#  1. 状态在成功叠加后，将立即刷新其回合计数。
# 
#  2. 对于默认状态（利用 add_state 添加的状态）：
#
#    1）同ID的状态共用一个回合计数。
#
#    2）使用 battler.remove_state(state_id) 将消除全部层数。
#
#    3）使用 battler.reduce_state_level(state_id, v) 能指定消除层数。
#
#  3. 对于状态对象（利用 add_state_ex 添加的状态）：
#
#    1）同一时刻只会有一个该ID的状态对象。
#
#    2) 再次附加时，不论层数是否成功增加，
#       都将覆盖当前状态对象的 来源战斗者battler_from、计数count、扩展参数ps 。
#
#  4. 数据库-状态的特殊能力、添加能力等都会按层数进行倍增、倍乘。
#
#----------战斗者Battler 新增方法-----------
#
#    .state_level(state_id)               →  获取 默认状态 的已附加层数
#
#    .state_ex_level(state_id)            →  获取 状态对象 的已附加层数
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 状态到达指定层数时触发脚本                   【RGSS状态和状态对象】
#
#-----------------设置方式-----------------
#
# - 在 数据库-状态 的备注中填写：
# 
#      <whenlevel 数字>...</whenlevel>
#
#   其中 数字 为 正整数，为该状态附加到该层数时，才执行脚本。
#
#   其中 ... 替换为伤害公式，
#         可以用 a 代表施加该状态的来源战斗者（仅状态对象有效，如果是RGSS状态，请不要使用），
#                b 代表当前有该状态的战斗者，
#                s 代表开关组，v 代表变量组，
#               id 代表当前状态的id，l 代表当前状态的层数。
#
#   如 <whenlevel 1>b.hp -= b.mhp * 0.1</whenlevel> 代表
#         状态叠加到1层时，立即损失10%MHP。
#
#   如 <whenlevel 3>b.hp -= b.mhp * 0.1; b.remove_state_ex(id)</whenlevel> 代表
#         状态叠加到3层时，立即损失10%MHP，并移除该状态对象全部层数。
#
#------------------注 意-------------------
#
#  1. 仅在状态附加时进行判定，状态减少时不会判定。
#
#  2. 如果未设置状态的最大叠加层数，则该项内容可能无效。
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 状态的最多同时存在数量                               【仅状态对象】
#
#-----------------设置方式-----------------
#
# - 在 数据库-状态 的备注中填写：
#
#      <层数 0> 或 <level 0> 或 不填写
#
#   同时在备注中填写：
#
#      <个数 数字> 或 <max 数字>
#
#   来设置该状态的最多同时存在个数。
#
#------------------注 意-------------------
#
#  1. 状态在附加前会判定当前数量，如果已经达到数量上限，则附加失败。
#
#  2. 如果设置了 <层数 数字> ，且数字为正整数，则该功能失效，
#     状态重复附加将变为给已有状态的层数+1，而不会附加新状态。
#
#  3. 如果未设置 <个数 数字>，则同时存在的状态数量无限制。
#
#----------战斗者Battler 新增方法-----------
#
#    .state_ex_sum(state_id)         →  获取已附加的状态对象的个数
#
#    .state_ex?(state_id, v=1)       →  是否已附加至少v个状态对象
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 状态的八维属性增加                           【RGSS状态和状态对象】
#
# - 在默认系统中，状态只能通过给角色增加 特性-能力-普通能力 来修改八维属性。
#   本插件尝试设计了与角色装备一致的，通过状态增加角色八维属性具体数值的方式。
#
#--------------设置：固定值--------------
#
# - 在 数据库-状态 的备注中填写：
#
#     <params>...</params>
#
#   其中 ... 替换为 属性名=数字 的反复组合，各个属性只能写一次：
#
#     1) 属性名 为 mhp mmp atk def mat mdf agi luk ，依次为数据库-角色的八维属性。
#
#     2) 数字   为 正整数 或 负整数 或 带 % 的百分数。
#
#   如 <params>mhp=50</params> 代表 最大生命值+50点
#   如 <params>mhp=5%</params> 代表 最大生命值+5%
#   如 <params>mat=5 luk=-3</params> 代表 魔法攻击+5点、幸运-3点
#
#--------------设置：动态值--------------
#
# - 在 数据库-状态 的备注中填写：
#
#     <atk>...</atk>
#
#   其中 ... 替换为伤害公式，返回值为该项属性的增减值，
#         可以用 a 代表施加该状态的来源战斗者（仅状态对象有效，如果是RGSS状态，请不要使用），
#                b 代表当前有该状态的战斗者，
#                s 代表开关组，v 代表变量组，
#               id 代表当前状态的id。
#
#   其中 atk 可以换成其它属性名（同上），但各个属性只能写一次。
#
#   如 <mhp>v[1]</mhp> 代表 最大生命值 + 1号变量的值
#   如 <agi>v[2]-1</agi> 代表 敏捷值 + 2号变量的值 - 1
#
#------------------注 意-------------------
#
#  1. 状态如果有多层，则实际附加的属性值将 乘以 状态层数。
#
#  2. 属性最终值 = (A + B) * C * (1 + D * 0.25 + State_D) + State_B1 + State_B2
#
#     其中 A 是 数据库-角色/敌人 中设置的值
#          B 是 数据库-武器/护甲、游戏过程中事件-增减属性值 中的值
#          C 是 数据库-角色/职业/武器/护甲/敌人/状态 的普通能力倍率变化 连乘后的值
#          D 是 战斗中属性的 BUFF - DEBUFF 的层数 
#    State_D 是 全部状态附加的属性的固定百分比值的和
#    State_B1是 全部状态附加的属性的固定值的和
#    State_B2是 全部状态附加的属性的动态值的和
#
#     如 被附加了带有 <params>mhp=5%</params> 的状态A 和
#        带有 <params>mhp=15</params>的状态B，且 MHP 的buff层数为 0，
#        则该角色的最终MHP = 原始MHP * (1 + 0 x 0.25 + 0.05) + 15
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 状态的自动减少时机（覆盖）                    【RGSS状态和状态对象】
#
# - 在默认系统中，状态的自动减少时机仅有 行动结束时 和 回合结束时，
#   受伤解除 和 战斗解除 都是无视计数直接消除状态，不属于自动减少。
#   本插件尝试将自动减少时机进行扩展，方便设计更灵活多样的状态。
#
#-----------------设置方式-----------------
#
# - 在 数据库-状态 的备注中填写：
#
#      <设置时机 时机数字>  或  <set timing 时机数字> 
#
#  “时机数字”为该状态计数自动减1的时机，替换为下列之一：
#
#     -99 → 战斗结束时（注意：不要勾选 数据库-状态 中的战斗结束时解除！）
#       1 → 角色自身行动结束时   2 → 战斗回合结束时
#       3 → 角色造成伤害时       4 → 角色受到伤害时
#      13 → 角色造成暴击伤害时  14 → 角色受到暴击伤害时
#      23 → 角色造成治疗时      24 → 角色受到治疗时
#       5 → 角色攻击失误未命中时 6 → 角色受击成功闪避时
#       7 → 角色死亡时          8 → 角色伤害处理前
#
#------------------注 意-------------------
#
#  1. 数据库-状态中设置的 自动解除时机 将失效，持续回合数 将作为该时机的计数。
#
#  2. 时机数字的 3/4/13/14/23/24 都在 on_damage 方法里进行计数-1 ，
#     如果用了比如【技能多段伤害 by老鹰】，则会多次触发计数-1 。
#
#------------------高 级-------------------
#
# - 编写你自己的“时机数字”：
#
#  1. “时机数字”不局限于上述 4 类，你也可以编写自己的特殊时机。
#
#    假如你想编写 时机数字5 ，代表 击杀敌人时 ，则需要以下几步：
#
#    1) 数据库-状态的备注栏中填写 <set timing 5>
#
#    2) 由于 Game_Battler 的 execute_damage(user) 方法应用了受到的伤害，
#       可以在方法最后增加
#             user.update_state_turns_ex(5) if self.hp <= 0
#       如果角色hp<=0，攻击方的全部时机为5的状态 计数-1 ，且计数=0时自动解除。
#
#    3) 同样可以编写 <timing 5>...</timing> 来处理击杀敌人时的伤害公式。
#
#  2. 对于当前行动/回合中才附加的新状态，在行动结束/回合结束时不处理 计数-1 。
#
#     但如果你的时机在 battler.on_action_end 方法后处理，
#       由于该方法中清除了附加新状态的数组，
#       后续再调用 battler.update_state_turns_ex(时机数字) 时，
#       就没法剔除当前行动/回合中才附加的新状态，导致多执行了一次 计数-1 。
#
#     为了避免该问题，你可以按以下顺序操作：
#
#    1) 调用 battler.eagle_restore_added_states，
#        将 on_action_end 执行前的“附加新状态信息”再读取出来。
#
#    2) 调用 update_state_turns_ex(时机数字) ，处理状态的伤害计算。
#
#    3) 调用 battler.result.added_states.clear 重置“附加新状态信息”。
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 状态的自动减少时机（追加）                           【仅状态对象】
#
# - 有时一些状态需要既有回合计数，又有受击计数，
#   本插件尝试增加了另外的自动减少时机，方便设计更灵活多样的状态。
#
#-----------------设置方式-----------------
#
# - 在 数据库-状态 的备注中填写：
#
#      <增加时机 时机数字 v=计数>  或  <add timing 时机数字 v=计数> 
#
#  “时机数字”为该状态计数自动减1的时机，具体见 △ 状态的自动减少时机（覆盖）。
#
#  “计数” 为该时机的初始计数值，需要为正整数。
#
#------------------注 意-------------------
#
#  1. 与默认的自动减少时机互相独立。
#
#  2. 可设置多个额外增加的时机，其中任一个计数为 0 时将自动移除状态。
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 状态的自动减少与最大叠加层数的交互                    【仅状态对象】
#
# - 在默认系统中，状态的回合计数减少到 0 时，将消除全部同ID的状态。
#   本插件中的默认状态同理，不管目前多少层，都会在回合计数归零时一起消除。
#
# - 对于状态对象，本插件增加了一个特性：在计数归零时仅移除一层，并重置计数。
#
#-----------------设置方式-----------------
#
# - 在 数据库-状态 的备注中填写：
#
#     <层数抵扣消除>  或者  <reduce one level>
#
#   那么对于设置了 <层数 数字> 且数字为正数的状态，
#     如果目前层数大于1，将在计数为0时，仅减少1层，而不消除全部层数，且计数重置。
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 状态的伤害计算                               【RGSS状态和状态对象】
#
# - 在默认系统中，中毒状态只能通过给 回合结束时生命恢复 设置负值，来当做中毒。
#   本插件尝试设计了与技能公式一致的能自定义触发时机的伤害计算。
#
#-----------------设置方式-----------------
#
# - 在 数据库-状态 的备注中填写：
#
#    <timing 类型>...</timing>
#
#   其中 类型 为该伤害计算的触发时机的数字，
#        -1 → 状态被附加时  -2 → 状态被解除时
#        （其他可用类型请见 △ 状态的自动减少时机）
#
#   一些时机的特别处理：
#
#        7 → 角色死亡时：
#           如果状态伤害处理后hp大于0，则会阻止死亡，但状态计数依然会减少。
#
#        8 → 技能生效后，但角色受到伤害前：
#           此时状态的伤害计算不再独立处理，而是会覆盖原本的技能伤害，
#           若结果为正数，则为伤害，否则将变为治疗。
#           在伤害公式中，可以使用 damage 获取技能原本的伤害值。
#           将按照数据库中设置的状态优先级由小到大逐个计算并覆盖。
#
#   其中 ... 替换为伤害公式，
#         可以用 a 代表施加该状态的来源战斗者（仅状态对象有效，如果是RGSS状态，请不要使用），
#                b 代表当前有该状态的战斗者，
#                s 代表开关组，v 代表变量组，
#               id 代表当前状态的id，l 代表当前状态的层数。
#
#   如 <timing 1>a.atk * 0.5</timing> 代表
#         战斗者行动结束时，受到状态来源战斗者的 atk * 0.5 的伤害。
#
#   如 <timing 2>b.mhp * 0.05</timing> 代表
#         战斗者回合结束时，受到自身最大生命值5%的伤害。
#
#------------------注 意-------------------
#
#  1. 如果状态的最大层数为0，即不可叠加，则每个状态都会触发一次伤害计算。
#
#     如果状态的最大层数为正数，则只会触发一次伤害计算，
#       请自己在伤害公式中利用 l 来处理层数对伤害的影响。
#
#  2. 可以反复填写多次，以对不同时机进行设置。
#     对同一时机填写多次时，取最后一次的设置。
#
#  3. 状态的自动减少时机与该伤害计算互相独立处理，
#     如状态设置为回合结束时消除，但备注栏设置 <timing 1>...</timing> ，
#       那么在角色行动结束时同样会进行伤害计算。
#
#  4. 目前版本中，造成的伤害为真实伤害，不会暴击，不受其它增伤减伤影响。
#
#  5. 当前仅兼容了YEA-Ace Battle Engine的伤害数字pop显示，
#     如果你有其他显示伤害的方式，请在 process_timing_formula 方法中添加。
#
#----------战斗者Battler 新增方法-----------
#
#    .trigger_state_timing(state_id, timing)
#
#      → 触发指定ID的RGSS状态和状态对象的指定时机的伤害计算（不会减少计数）。
#
#        其中 state_id 为 nil 时，触发全部状态；
#                      为 数字 时，触发ID为该数字的RGSS状态和状态对象；
#                      为 数组 时，触发ID在该数组内的RGSS状态和状态对象。
#             timing   为 nil 时，触发全部时机的伤害计算；
#                      为 数字 时，触发该数字的时机的伤害计算；
#                      为 数组 时，触发该数组内的时机的伤害计算。
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 状态的帮助文本                               【RGSS状态和状态对象】
#
#-----------------使用方式-----------------
#
# - 利用全局方法获取指定状态的帮助文本：
#
#      STATE_EX.get_state_help(_state, _battler=nil) 
#
#   其中 _state 为 数据库-状态 ID 或者 $data_states[id] 或者 Data_StateEX 对象。
#   其中 _battler 为 战斗者，在战斗中将增加一些实时信息。
#
# - 获取指定战斗者全部状态的帮助文本：
#
#      STATE_EX.get_states_help_text(battler)
#
#------------------注 意-------------------
#
#    1. 状态名字中的 (..) 或 [..] 将识别为备注信息，自动删去。
#    2. 状态备注栏中可以编写 <help>...</help> 来增加帮助文本。
#

#-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-
# △ 状态的标签                                   【RGSS状态和状态对象】
#
# - 在默认系统中，状态都是互相独立的，无法对某一类状态进行批量处理。
#   本插件为状态增加了 标签，对拥有指定标签的状态能够进行统一处理。
#
#-----------------设置方式-----------------
#
# - 在 数据库-状态 的备注中填写（可多次填写）：
#
#      <标签: name> 或者 <tag: name>
#
#-----------------使用方式-----------------
#
# - 获取战斗者的包含指定标签的状态数组：
#
#     states_array = battler.get_states(tag, timing=nil)
#
#   其中 tag 为字符串，是状态备注栏中编写的标签的 name。
#   其中 timing 为筛选指定自动减少时机的状态：
#                nil - 不筛选，返回全部含有 tag 标签的状态；
#               数字 - 返回既含有 tag 标签，又是指定时机的状态；
#               数组 - 返回既含有 tag 标签，自动减少时机又在该数组内的状态。
#                  具体自动减少时机的数字请见  △ 状态的自动减少时机  的说明。
#
#   返回的 states_array 为 RGSS状态序号 与 状态对象 的数组。
#
#   示例：
#     a = battler.get_states("debuff",1)
#       → 获取战斗者带有 <tag:debuff> 并且 行动结束时计数减一 的全部状态的数组。
#
#   相应的，也有获取战斗者的不包含指定标签的状态数组：
#
#     states_array = battler.get_states_no_tag(tag, timing=nil) 
#
#   其中参数一致，仅筛选条件为 不包含 tag。
#
# - 为战斗者的状态数组中的全部状态增减计数：
#
#     battler.add_states_count(states_array, v)
#
#   其中 states_array 为 RGSS状态序号 与 状态对象 的数组。
#   其中 v 为计数的增减量。
#
#   注意：若计数减少到 0 或负数，将自动移除状态。
#
#   示例：
#     battler.add_states_count(a, -1)
#       → 接上，战斗者带有 <tag:debuff> 并且 行动结束时计数减一 的全部状态直接减一计数。
#
# - 移除战斗者的状态数组中的全部状态：
#
#     battler.remove_states(states_array)
#

#==============================================================================
#                                 × 帮助完毕 × 
#==============================================================================

module STATE_EX 
  #--------------------------------------------------------------------------
  # ○ 获取战斗者全部状态的帮助文本
  #--------------------------------------------------------------------------
  def self.get_states_help_text(battler)
    t = ""
    battler.states.uniq.each do |state|
      t += get_state_help(state, battler)
      t += "\n"
    end
    battler.states_ex.each do |state|
      t += get_state_help(state, battler)
      t += "\n"
    end
    return t
  end

  # 获取指定状态的帮助文本
  def self.get_state_help(_state, _battler=nil) 
    # RPG::State 或 STATE_EX::Data_StateEX 或 state_id
    rgss_state, data_state = get_rgss_state_data_state(_state)
    return "" if rgss_state == nil
    t = ""
    name = rgss_state.name
    # 特别的，状态名字中的 (..) 或 [..] 为备注信息，需要去除
    name.gsub!(/\(.*\)|\[.*\]/) { "" }
    t += get_state_help_text_name(rgss_state.icon_index, name)
    # 如果传入了battler，则增加层数、解除时机
    if _battler
      # 叠加层数
      v = 0 
      if data_state # 如果是状态对象
        v = _battler.state_ex_level(rgss_state.id)
      else # 默认的状态
        v = _battler.state_level(rgss_state.id)
      end
      t += get_state_help_text_level(v)
    end
    # 标签
    t += get_state_tags(rgss_state)
    if _battler
      # 自动解除时机
      v2 = 0  # 状态计数
      if data_state # 如果是状态对象
        v2 = data_state.count
        type = data_state.count_type
      else # 默认的状态
        v2 = _battler.state_turns[rgss_state.id] || 0
        type = rgss_state.auto_removal_timing
      end
      t += get_state_help_text_count(type, v2)
      # 增加的自动解除时机
      if data_state and data_state.more_count?
        data_state.count_more.each do |_type, _v2|
          t += get_state_help_text_count(_type, _v2)
        end
      end
      # 层数大于1时，抵扣解除
      t += get_state_help_text_level_for_erase(v, rgss_state)
      # 受伤解除
      t += get_state_help_text_on_damage(rgss_state) 
    end
    # 备注中的帮助文本
    t += get_state_help_text_note(rgss_state.note)
    return t
  end
  
  # 获取状态图标和名称的帮助文本
  def self.get_state_help_text_name(icon_index, name) 
    "【\ei[#{icon_index}]#{name}】"
  end
  
  # 获取状态层数的帮助文本
  def self.get_state_help_text_level(v)
    if v > 1
      "(\ec[17]#{v}\ec[0]层)"
    else
      ""
    end
  end
  
  # 获取状态的标签的帮助文本
  def self.get_state_tags(rgss_state)
    t = ""
    rgss_state.tags.each do |tag|
      _t = get_state_tag_text(tag)
      t += _t
    end
    t
  end
  
  # 自定义标签的显示文本
  def self.get_state_tag_text(tag)
    case tag
    when "buff"  ; return "「\ec[1]有益\ec[0]」"
    when "debuff"; return "「\ec[10]有害\ec[0]」"
    when "other" ; return "「\ec[7]其它\ec[0]」"
    else; return "「#{tag}」"
    end
  end
  
  # 获取状态自动减少时机的帮助文本
  def self.get_state_help_text_count(type, v) 
    if v != 0
      case type
      when -99; return "(\ec[17]#{v}\ec[0]场战斗解除)"
      when 1; return "(\ec[17]#{v}\ec[0]次行动解除)"
      when 2; return "(\ec[17]#{v}\ec[0]回合解除)"
      when 3; return "(造成\ec[17]#{v}\ec[0]次伤害解除)"
      when 4; return "(受到\ec[17]#{v}\ec[0]次伤害解除)"
      when 5; return "(\ec[17]#{v}\ec[0]次攻击失误后解除)"
      when 6; return "(\ec[17]#{v}\ec[0]次闪避后解除)"
      when 7; return "(\ec[17]#{v}\ec[0]次死亡后解除)"
      when 8; return "(受到\ec[17]#{v}\ec[0]次攻击解除)"
      when 13; return "(暴击\ec[17]#{v}\ec[0]次解除)"
      when 14; return "(受到\ec[17]#{v}\ec[0]次暴击解除)"
      when 23; return "(治疗\ec[17]#{v}\ec[0]次解除)"
      when 24; return "(受到\ec[17]#{v}\ec[0]次治疗解除)"
      # 此为自定义的时机
      #  需要自己把 battler.update_state_turns_ex(10) 放到脚本中对应位置
      when 10; return "(\ec[17]#{v}\ec[0]次投掷解除)"
      end
    end
    return "(不自动解除)"
  end
  
  # 获取状态在自动减少时可以用层数抵扣的帮助文本
  def self.get_state_help_text_level_for_erase(v, rgss_state)
    if v > 1
      if rgss_state.reduce_one_level
        return "(单次解除\ec[17]1\ec[0]层)"
      else
        return "(单次全部解除)"
      end
    end
    return ""
  end
  
  # 获取状态受伤概率解除的帮助文本
  def self.get_state_help_text_on_damage(rgss_state)
    if rgss_state.remove_by_damage
      v = rgss_state.chance_by_damage
      return "(受伤时\ec[17]#{v}%\ec[0]解除)"
    end
    return ""
  end
  
  # 获取状态在备注栏中额外增加的帮助文本
  def self.get_state_help_text_note(note)
    t = ""
    note.scan(/<help>(.*?)<\/help>/mi).each do |_params|
      _t = _params[0]
      _t.gsub!(/\\n/i) { "\n" }
      _t.gsub!(/\r/i) { "" }
      t += _t
    end
    return t
  end
  
  #--------------------------------------------------------------------------
  # ● 【扩展用】方便撰写popup
  #--------------------------------------------------------------------------
  def self.state_ex_when_add(state_ex)  # 状态附加时执行的内容
  end
  def self.state_ex_when_remove(state_ex) # 状态解除时执行的内容
  end
  def self.state_ex_when_trigger(state_ex) # 状态被触发时执行的内容 
    # 此时 state_ex.battler.result.hp_damage 为已经造成的伤害值或治疗值
    # 兼容：YEA战斗系统的伤害pop
    state_ex.battler.make_damage_popups(state_ex.battler_from) if $imported["YEA-BattleEngine"]
  end

  #--------------------------------------------------------------------------
  # ○【常量】基础属性与对应ID
  #--------------------------------------------------------------------------
  PARAMS_TO_ID = {
    :mhp => 0, :mmp => 1, :atk => 2, :def => 3,
    :mat => 4, :mdf => 5, :agi => 6, :luk => 7,
  }
  
  #--------------------------------------------------------------------------
  # ○【读取】数据库-状态 的备注栏
  #--------------------------------------------------------------------------
  # 读取状态最大叠加层数
  def self.read_note_level(t)
    t =~ /<(层数|level) *(\d+)>/i
    return $2 ? $2.to_i : 0
  end
  
  # 读取层数及对应脚本
  def self.read_note_level_eval(t, level_evals)
    t.scan(/<whenlevel ?([-\d]+)>(.*?)<\/whenlevel>/mi).each do |params|
      level = params[0].to_i
      level_evals[level] = params[1] 
    end
  end
  
  # 读取状态最多同时存在个数
  def self.read_note_max(t)
    t =~ /<(个数|max) *(\d+)>/i
    return $2 ? $2.to_i : 0
  end

  # 读取状态附加的属性值（固定值）
  def self.read_note_params(t, param_rate, param_plus)
    t.scan(/<params>(.*?)<\/params>/mi).each do |params|
      h = EAGLE_COMMON.parse_tags(params[0])
      h.each do |sym, v|
        param_id = STATE_EX::PARAMS_TO_ID[sym]
        if v[-1] == '%'
          param_rate[param_id] += v[0..-1].to_i * 0.01
        else
          param_plus[param_id] += v.to_i
        end
      end
    end
  end

  # 读取状态附加的属性值（动态值）
  def self.read_note_param_dynamic(t, param_dynamic)
    STATE_EX::PARAMS_TO_ID.each do |sym, id|
      t =~ /<#{sym}>(.*?)<\/#{sym}>/mi
      next if $1 == nil
      param_dynamic[id] = $1
    end
  end

  # 读取状态在指定时机执行的公式
  def self.read_note_timings(t, timing_evals)
    t.scan(/<timing ?([-\d]+)>(.*?)<\/timing>/mi).each do |params|
      timing = params[0].to_i
      timing_evals[timing] = params[1] 
    end
  end

  # 读取状态的自动解除时机（覆盖数据库的设置）
  def self.read_note_set_timing(t)
    t =~ /<(设置时机|set timing) ?(-?\d+)>/i
    return $2 ? $2.to_i : 0
  end
  
  # 读取状态的自动解除时机（额外增加的设置）
  def self.read_note_add_timing(t)
    a = {}
    t.scan(/<(增加时机|add timing) ?(-?\d+) +v=(\d+)>/i).each do |params|
      a[$2.to_i] = $3.to_i
    end
    return a
  end

  # 读取死亡后也保留状态的标志
  def self.read_note_reserve_when_die(t)
    return (t =~ /<死亡保留|reserve when die>/i) != nil
  end

  # 读取状态层数抵扣消除的标志
  def self.read_note_level_reduce(t)
    return (t =~ /<层数抵扣消除|reduce one level>/i) != nil 
  end
  
  # 读取状态锁血的数值或比例值，及开关
  def self.read_note_hp_lock(t)
    t =~ /<(锁血|hp lock) *:? *(.*?)(%)? (.*?)>/i
    if $2
      v = $2.to_i
      v = v * 1.0 / 100 if $3
      sid = $4.to_i
      return v, sid
    end
    return nil
  end

  # 读取状态的标签数组
  def self.read_note_tags(t)
    a = []
    t.scan(/<(标签|tag) *:? *(.*?)>/i).each do |_t|
      a.push(_t[1])
    end
    a
  end
  
  #--------------------------------------------------------------------------
  # ○ 根据传入的值，返回RGSS状态对象和StateEX状态对象
  #  传入 RPG::State 或 STATE_EX::Data_StateEX 或 状态的数据库id
  #--------------------------------------------------------------------------
  def self.get_rgss_state_data_state(_state)
    rgss_state = nil
    data_state = nil
    if _state.is_a?(Integer)
      rgss_state = $data_states[_state]
      data_state = nil
    elsif _state.is_a?(RPG::State)
      rgss_state = _state
      data_state = nil
    elsif _state.is_a?(STATE_EX::Data_StateEX)
      rgss_state = _state.state
      data_state = _state
    end
    return rgss_state, data_state
  end
  
#==============================================================================
# ■ 数据类
#==============================================================================
class Data_StateEX
  attr_reader  :id, :level, :count, :count_type, :count_more
  attr_reader  :battler_from, :battler
  #--------------------------------------------------------------------------
  # ● 初始化
  #--------------------------------------------------------------------------
  def initialize(state_id, battler_from, battler, count, ps={})
    @flag_new = true  # 是否为新附加状态
    # 数据库中的状态ID原型
    @id = state_id
    # 附加该状态的来源战斗者
    @battler_from = battler_from
    # 状态附加的战斗者
    @battler = battler 
    # 状态计数减一的时机
    @count_type = state.auto_removal_timing # 0无，1行动结束，2回合结束
    # 状态在该计数为0时解除
    reset_count(count)
    # 当前叠加层数
    @level = 1
    # 其他扩展用
    @ps = ps
  end
  #--------------------------------------------------------------------------
  # ● 数据
  #--------------------------------------------------------------------------
  # 获取 RGSS状态对象
  def state;    $data_states[@id]; end

  # 获取显示的优先级
  def priority; $data_states[@id].priority; end

  # 获取特性计算时的对象
  def feature_objects;  [state] * @level;  end
  
  # 获取 RGSS状态 的数据库特性数组
  def features; state.features;    end
  
  # 获取 RGSS状态 的数据库备注
  def note;     state.note;        end
    
  # 获取附加的属性（最后的增减值）
  def param_plus(param_id); state.param_plus(param_id) * @level; end
    
  # 获取附加的属性倍率（与buff进行增量叠加）
  def param_rate(param_id); state.param_rate(param_id) * @level; end

  # 获取附加的属性（动态计算的增减值）
  def param_dynamic(param_id)
    state.param_dynamic(param_id, @battler, @battler_from) * @level
  end

  # 获取绑定了伤害计算的时机数字的数组
  def timings;  state.timing_evals.keys; end
    
  # 获取锁血值及开关
  def hp_lock; state.hp_lock; end
  def hp_lock_sw; state.hp_lock_sw; end
  
  #--------------------------------------------------------------------------
  # ● 判定
  #--------------------------------------------------------------------------
  # 判定是否移除该状态？
  def remove?
    return true if @count <= 0 
    if more_count?
      return true if @count_more.values.include?(0)
    end
    return false
  end
  
  # 判定计数自动减少时，是否可用层数抵消状态移除？
  def reduce_level_for_erase?
    self.state.reduce_one_level and @level > 1
  end
  # 处理用层数抵消状态移除
  def reduce_level_for_erase
    reset_count(@count_last)
    reduce(1)
  end
  
  # 判定是否包含指定tag
  def tag?(_tag); state.tag?(_tag); end
    
  # 判定是否有多重自动减少时机
  def more_count?
    @count_more and !@count_more.empty?
  end
    
  #--------------------------------------------------------------------------
  # ● 增加一层该状态
  #  （如果已经最高层数，则只更新计数）
  #--------------------------------------------------------------------------
  def add_up(battler_from, count, ps)
    @flag_new = true
    @battler_from = battler_from
    reset_count(count)
    @ps = ps
    f = false
    if add_up? 
      @level += 1
      process_level_formula(@level) # 处理层数增加后的脚本
      f = true
    end
    return f  # 返回是否成功叠加了一层
  end

  # 可以再叠加？
  def add_up?
    state.level > @level
  end
  
  #--------------------------------------------------------------------------
  # ● 增减计数
  #--------------------------------------------------------------------------
  def add_count(v)
    @count += v
  end
  
  # 重置计数
  def reset_count(v)
    @count = v
    @count_last = v
    if @count == nil
      variance = 1 + [state.max_turns - state.min_turns, 0].max
      @count = state.min_turns + rand(variance)
    end
    @count_more = state.timing_add.dup   # { 时机数字 => 计数 }
    @count_more.delete(@count_type)      # 删去重复的时机
  end
  
  #--------------------------------------------------------------------------
  # ● 减少v层该状态
  #  如果 v 为 nil ，则减少全部层数。
  #  如果已经 0 层了，则移除。
  #  返回实际减少的层数。
  #--------------------------------------------------------------------------
  def reduce(v=nil)
    c = 0
    v = @level if v == nil
    v.times do
      @level -= 1
      c += 1
      break @count = 0 if @level <= 0
    end
    return c
  end

  #--------------------------------------------------------------------------
  # ● 依据状态更新时机来更新计数
  #  如果传入的 timing 为 nil，则任意时刻的状态都要减少
  #--------------------------------------------------------------------------
  def update_count(timing, added_states=[], flag_formula=true)
    # 执行该时机的伤害公式
    process_timing_formula(timing) if flag_formula
    # 如果为新附加状态，且在例外状态数组中，比如本次行动才被附加的状态，则不减一
    f = @flag_new
    @flag_new = false  # 处理过一次跳过了，下一次必须减一
    return if f && added_states && added_states.include?(@id)
    return if process_count(timing)
    return if process_count_more(timing)
  end
  
  # 处理计数减一，返回 true 代表成功减一
  def process_count(timing)
    # 0 表示一直存在的状态，没有计数，不用减少
    return false if @count_type == 0
    # 查看是否要在该时机让计数减少，若 timing 为 nil，则必定处理减少
    return false if timing != nil and timing != @count_type
    @count -= 1
    return true
  end
  
  # 处理额外的计数减一，返回 true 代表成功减一
  def process_count_more(timing)
    @count_more.each do |_timing, _v|
      next if timing != nil and timing != _timing
      @count_more[_timing] -= 1
      return 
    end
  end
  
  #--------------------------------------------------------------------------
  # ● 处理指定时机的结算公式
  #--------------------------------------------------------------------------
  def process_timing_formula(timing, flag_apply=true)
    STATE_EX.state_ex_when_add(self)    if timing == -1 # 状态附加时执行的内容
    STATE_EX.state_ex_when_remove(self) if timing == -2 # 状态解除时执行的内容
    value = state.process_timing_eval(timing, @battler, @battler_from, @level)
    if flag_apply and value and value != 0
      @battler.result.clear_damage_values
      @battler.result.hp_damage += value
      @battler.hp -= value
      STATE_EX.state_ex_when_trigger(self)
    end
    return value
  end

  # 层数增加时的伤害计算
  def process_level_formula(level)
    value = state.process_level_eval(level, @battler, @battler_from)
    if value and value != 0
      @battler.result.clear_damage_values
      @battler.result.hp_damage += value
      @battler.hp -= value
    end
    return value
  end
end

end # end of module

#==============================================================================
# ■ 数据库-状态类
#==============================================================================
class RPG::State
  attr_reader :level, :level_evals, :max, :timing_evals
  attr_reader :reserve_when_die, :reduce_one_level, :hp_lock, :hp_lock_sw
  attr_reader :param_rate, :param_plus, :param_dynamic, :tags, :timing_add
  #--------------------------------------------------------------------------
  # ● 进入游戏时读取备注栏
  #--------------------------------------------------------------------------
  def reset_state_ex
    # 读取可叠加的层数
    @level = STATE_EX.read_note_level(note)
    # 层数及对应执行的脚本
    @level_evals = {}
    STATE_EX.read_note_level_eval(note, @level_evals)
    
    # 读取可同时存在的数量上限
    @max = STATE_EX.read_note_max(note)
    
    # 八项基础属性的倍率增减
    @param_rate = [0] * 8  # 8维属性的增量
    # 八项基础属性的数值增减
    @param_plus = [0] * 8  # 8维属性的增量
    STATE_EX.read_note_params(note, @param_rate, @param_plus)
    # 八项基础属性的动态数值增减
    @param_dynamic = [nil] * 8
    STATE_EX.read_note_param_dynamic(note, @param_dynamic)
    
    # 战斗时机的数字 => 执行的脚本
    @timing_evals = {}
    STATE_EX.read_note_timings(note, @timing_evals)
    
    # 状态计数减一的时机
    @raw_auto_removal_timing = @auto_removal_timing # 0无，1行动结束，2回合结束
    type = STATE_EX.read_note_set_timing(note)
    @auto_removal_timing = type == 0 ? @raw_auto_removal_timing : type
    
    # 额外增加的时机
    @timing_add = STATE_EX.read_note_add_timing(note)
    
    # 死亡也保留的状态
    @reserve_when_die = STATE_EX.read_note_reserve_when_die(note)

    # 用层数来抵扣消除的标记
    @reduce_one_level = STATE_EX.read_note_level_reduce(note)
    
    # 锁血的数值或比例值
    @hp_lock, @hp_lock_sw = STATE_EX.read_note_hp_lock(note)
    
    # 标签数组
    @tags = STATE_EX.read_note_tags(note)
  end
  #--------------------------------------------------------------------------
  # ● 八维属性增减
  #--------------------------------------------------------------------------
  # 获取该状态附加的属性（最后的增减值）
  def param_plus(param_id)
    @param_plus[param_id]
  end

  # 获取该状态附加的属性倍率（与buff进行增量叠加）
  def param_rate(param_id)
    @param_rate[param_id]
  end

  # 获取该状态附加的属性（动态计算的增减值）
  def param_dynamic(param_id, battler, battler_from)
    formula = @param_dynamic[param_id]
    return 0 if formula.nil?
    a = battler_from 
    b = battler
    v = $game_variables
    s = $game_switches
    id = @id
    begin
      value = Kernel.eval(formula).round
    rescue
      p "【错误】处理 #{b.name} 的 #{id} 号状态[#{@name}]的 #{param_id}号动态属性 对应脚本时报错：" 
      p $!
      return 0
    end
    return value
  end

  #--------------------------------------------------------------------------
  # ● 处理层数的公式
  #--------------------------------------------------------------------------
  def process_level_eval(level, battler, battler_from)
    formula = @level_evals[level]
    return nil if formula.nil?
    a = battler_from 
    b = battler
    v = $game_variables
    s = $game_switches
    id = @id
    damage = battler.result.hp_damage 
    begin
      value = Kernel.eval(formula).floor
    rescue
      p "【错误】处理 #{b.name} 的 #{id} 号状态[#{@name}]的 level=#{level} 对应脚本时报错：" 
      p $!
      return nil
    end
    return value
  end
  #--------------------------------------------------------------------------
  # ● 处理伤害公式
  #--------------------------------------------------------------------------
  def process_timing_eval(timing, battler, battler_from, level)
    formula = @timing_evals[timing]
    return nil if formula.nil?
    a = battler_from 
    b = battler
    v = $game_variables
    s = $game_switches
    l = level 
    id = @id
    damage = battler.result.hp_damage 
    begin
      value = Kernel.eval(formula).floor
    rescue
      p "【错误】处理 #{b.name} 的 #{id} 号状态[#{@name}] timing=#{timing} 对应脚本时报错：" 
      p $!
      return nil
    end
    return value
  end
  #--------------------------------------------------------------------------
  # ● 判断是否包含指定tag
  #--------------------------------------------------------------------------
  def tag?(_tag)
    @tags.include?(_tag)
  end
end

#==============================================================================
# ■ DataManager
#==============================================================================
class << DataManager
  #--------------------------------------------------------------------------
  # ● 读取数据库备注，进行额外设置
  #--------------------------------------------------------------------------
  alias eagle_state_ex_load_database load_database
  def load_database
    eagle_state_ex_load_database
    $data_states.each { |s| s.reset_state_ex if s }
  end
end

#==============================================================================
# ■ Game_BattlerBase
#==============================================================================
class Game_BattlerBase
  attr_reader  :state_turns, :states_ex
  #--------------------------------------------------------------------------
  # ● 初始化对象
  #--------------------------------------------------------------------------
  alias eagle_states_ex_initialize initialize
  def initialize
    eagle_states_ex_initialize
    @hp = 1  # 避免在初始化时 refresh 后附加死亡状态
  end
  #--------------------------------------------------------------------------
  # ● 针对 普通能力 的扩展
  #--------------------------------------------------------------------------
  # 获取 普通能力 的值
  def param(param_id)
    value = param_init(param_id)
    # 数据库中设置的 角色/职业/武器/护甲/敌人/状态 的普通能力倍率变化
    #  连乘后的倍率
    value *= param_rate(param_id) 
    # 战斗中的buff影响的倍率
    value *= param_buff_rate(param_id)
    # 状态增加的值
    value += param_plus_state(param_id)
    # 确保在范围内
    [[value, param_max(param_id)].min, param_min(param_id)].max.to_i
  end
  
  # 能力的初始值
  def param_init(param_id)
    # 数据库-角色/敌人 中设置的基础数值
    value = param_base(param_id) 
    # 数据库-武器/护甲、游戏过程中事件-增减属性值 中额外的增加值
    value += param_plus(param_id)
    return value
  end

  # 获取普通能力的强化／弱化变化率
  alias eagle_state_ex_param_buff_rate param_buff_rate
  def param_buff_rate(param_id)
    v = eagle_state_ex_param_buff_rate(param_id)
    # （新增）因为 状态扩展 而额外增减的属性倍率值
    v += states.compact.inject(0) { |r, item|
      r += item.param_rate(param_id) }
    v += @states_ex.compact.inject(0) { |r, item|
      r += item.param_rate(param_id) }
    v 
  end
  
  # （新增）因为 状态扩展 而额外增减的属性值
  def param_plus_state(param_id)
    value = 0
    value += states.compact.inject(0) { |r, item|
      r += item.param_plus(param_id)
      r += item.param_dynamic(param_id, self, nil)
    }
    value += @states_ex.compact.inject(0) { |r, item|
      r += item.param_plus(param_id)
      r += item.param_dynamic(param_id)
    }
    return value
  end
  
  #--------------------------------------------------------------------------
  # ● 外部调用
  #--------------------------------------------------------------------------
  # 是否含有指定id的 RGSS状态 或 状态对象
  alias eagle_state_ex? state?
  def state?(state_id)
    eagle_state_ex?(state_id) || state_ex?(state_id)
  end
  
  # 是否含有至少 v 个指定id的状态对象
  def state_ex?(state_id, v=1)
    @states_ex = [] if @states_ex.nil?
    @states_ex.count {|s| s.id == state_id } >= v
  end

  # 获取指定id的状态对象
  def get_state_ex(state_id)
    @states_ex.each {|s| return s if s.id == state_id }
  end

  # 获取指定id的RGSS状态的已叠加层数
  def state_level(state_id)
    @states.count(state_id)
  end
  
  # 获取指定id的状态对象的已叠加层数
  def state_ex_level(state_id)
    v = 0
    @states_ex.each {|s| v = s.level if s.id == state_id && s.level > v }
    return v
  end

  # 获取指定id的状态对象的已附加个数
  def state_ex_sum(state_id)
    return @states_ex.count {|s| s.id == state_id }
  end
  
  #--------------------------------------------------------------------------
  # ● 为 状态对象 兼容默认方法
  #--------------------------------------------------------------------------
  # 更改 HP 
  alias eagle_states_ex_hp hp=
  def hp=(hp)
    get_all_states.each do |s|
      if s.is_a?(Integer) # RGSS状态
        state = $data_states[s]
      else # Data_StateEX
        state = s
      end
      if state.hp_lock 
        flag = false
        if state.hp_lock < 1 and hp_rate < state.hp_lock
          hp = (state.hp_lock * mhp).floor
          flag = true
        elsif state.hp_lock > 1 and @hp < state.hp_lock
          hp = state.hp_lock
          flag = true
        end
        $game_switches[state.hp_lock_sw] = true if flag
      end
    end
    eagle_states_ex_hp(hp)
  end
  
  # 清除状态信息
  alias eagle_states_ex_clear_states clear_states
  def clear_states
    eagle_states_ex_clear_states
    @states_ex = [] # Data_StateEX
  end

  # 获取所有拥有特性的实例的数组
  alias eagle_states_ex_feature_objects feature_objects
  def feature_objects
    eagle_states_ex_feature_objects + @states_ex.collect { |s| s.feature_objects }.flatten
  end
  
  # 获取当前状态的图标编号数组
  def state_icons
    # 先合到一起排序，再导出图标
    s1 = states.uniq
    s2 = @states_ex.collect { |data| data.state }
    ss = (s1+s2).sort_by {|s| [-s.priority, s.id] }
    icons = ss.collect {|s| s.icon_index }
    icons.delete(0)
    icons
  end

  # 获取限制状态
  #  从当前附加的状态中获取限制最大的状态 
  alias eagle_state_ex_restriction restriction
  def restriction
    v = eagle_state_ex_restriction
    v2 = @states_ex.collect {|s| s.state.restriction }.push(0).max
    [v, v2].max
  end
end

#==============================================================================
# ■ Game_Battler
#==============================================================================
class Game_Battler < Game_BattlerBase
  #--------------------------------------------------------------------------
  # ● 针对 RGSS状态
  #--------------------------------------------------------------------------
  # 附加RGSS状态
  def add_state(state_id)
    if state_addable?(state_id)
      # 如果可以叠层且未达上限，或者未附加
      v = $data_states[state_id].level
      if (eagle_state_ex?(state_id) && v > 1 && v > state_level(state_id)) || 
        !eagle_state_ex?(state_id)
        add_new_state(state_id)
        process_state_timing_eval($data_states[state_id], -1) # 处理附加时的伤害计算
        process_state_level_eval($data_states[state_id]) # 处理层数的伤害计算
      end
      reset_state_counts(state_id)
      @result.added_states.push(state_id).uniq!
    end
  end

  # 减少RGSS状态的层数
  def reduce_state_level(state_id, v=nil)
    if state?(state_id)
      revive if state_id == death_state_id
      if eagle_state_ex?(state_id) && $data_states[state_id].level > 1
        # 如果可以叠层，则减去对应层数
        v = state_level(state_id) if v.nil?
        v.times do
          _i = @states.find_index(state_id)
          if _i
            @states.delete_at(_i) 
            # 处理移除时的伤害计算
            process_state_timing_eval($data_states[state_id], -2)
          end
        end
      else # 否则，全部清除
        erase_state(state_id)
      end
      refresh
      @result.removed_states.push(state_id).uniq!
      if $imported["YEA-BattleEngine"]
        make_state_popup(state_id, :rem_state)
      end
    end
  end
  
  # 消除状态（全部层数）
  def erase_state(state_id)
    v = state_level(state_id)
    v.times { process_state_timing_eval($data_states[state_id], -2) }
    super(state_id)
  end
  
  # 更新状态的计数
  #  timing → 1-行动结束时  2-回合结束时
  def update_state_turns_ex(timing = 1)  # 针对 RGSS状态
    states.uniq.each do |state|
      next if state.nil?
      # 处理伤害计算
      process_state_timing_eval(state, timing)
      # 如果是本次行动增加的状态，则不减1
      next if @result.added_states && @result.added_states.include?(state.id)
      if state.auto_removal_timing == timing
        @state_turns[state.id] -= 1
        remove_state(state.id) if @state_turns[state.id] == 0
      end
    end
    update_state_ex_counts(timing) # 增加针对 Data_StateEX 的，避免全部写两次
  end
  def update_state_turns # 不再需要默认的这个方法了，清空
  end
  
  # 处理默认状态的伤害计算
  def process_state_timing_eval(state, timing)
    value = state.process_timing_eval(timing, self, nil, state_level(state.id))
    if value and value != 0
      @result.clear_damage_values
      @result.hp_damage = value
      self.hp -= value
    end
  end
  # 处理默认状态的层数的伤害计算
  def process_state_level_eval(state)
    level = state_level(state.id)
    value = state.process_level_eval(level, self, nil)
    if value and value != 0
      @result.clear_damage_values
      @result.hp_damage = value
      self.hp -= value
    end
  end
  
  #--------------------------------------------------------------------------
  # ● 针对 状态对象
  #--------------------------------------------------------------------------
  # 附加状态对象
  def add_state_ex(state_id, battler_from=nil, count=nil, ps={})
    if state_addable?(state_id)
      die if state_id == death_state_id
      if state_ex?(state_id) && $data_states[state_id].level >= 1
        # 可叠层的状态，同时仅会存在一个，找到它，进行层数增加
        d = get_state_ex(state_id)
        d.add_up(battler_from, count, ps)
        d.process_timing_formula(-1)
      else # 不可叠层的，则直接增加一个新的状态对象
        v = state_ex_sum(state_id); maxv = $data_states[state_id].max
        return if maxv > 0 and v >= maxv
        d = STATE_EX::Data_StateEX.new(state_id, battler_from, self, count, ps)
        @states_ex.push(d)
        d.process_timing_formula(-1)
      end
      on_restrict if restriction > 0
      sort_states_ex
      refresh
      @result.added_states.push(state_id).uniq!
      if $imported["YEA-BattleEngine"]
        make_state_popup(state_id, :add_state)
      end
    end
  end

  # 状态对象排序（高优先度显示的状态排在前面）
  def sort_states_ex
    @states_ex = @states_ex.sort_by {|d| [-$data_states[d.id].priority, d.id] }
  end

  # 解除 v 个或 v 层状态对象
  def remove_state_ex(state_id, v=nil)
    if state_ex?(state_id)
      revive if state_id == death_state_id
      if state_ex?(state_id) && $data_states[state_id].level >= 1
        # 可叠层的状态，同时仅会存在一个，找到它，进行层数减少
        d = get_state_ex(state_id)
        c = d.reduce(v) # 返回实际减少的层数
        c.times { d.process_timing_formula(-2) }
        # 如果计数为 0 则删去
        @states_ex.delete(d) if d.remove?
      else # 不可叠层的状态，则按个数删
        v = @states_ex.count { |s| s.id == state_id } if v.nil?
        v.times do 
          _i = @states_ex.index { |s| s.id == state_id }
          break if _i == nil
          @states_ex[_i].process_timing_formula(-2)
          @states_ex.delete_at(_i)
        end
      end
      refresh
      @result.removed_states.push(state_id).uniq!
      if $imported["YEA-BattleEngine"]
        make_state_popup(state_id, :rem_state)
      end
    end
  end
  
  # 更新状态的计数
  #  timing → 1-行动结束时  2-回合结束时
  #  在 update_state_turns_ex 中调用
  def update_state_ex_counts(timing = 1)  # 针对 状态对象
    @states_ex.each { |data| data.update_count(timing, @result.added_states) }
    # 删去需要移除的状态
    @states_ex.delete_if { |data| check_state_ex_remove?(data) }
  end
  
  # 处理指定 状态对象 的移除
  #  ignore_count - true 代表无视状态计数，false 代表状态计数为0才消除
  #  返回 true 代表需要从 @states_ex 中删除
  def check_state_ex_remove?(state, ignore_count=false)
    f = ignore_count ? true : state.remove?
    if f  # 已达成移除条件
      state.process_timing_formula(-2)
      if $imported["YEA-BattleEngine"]
        make_state_popup(state.id, :rem_state)
      end
      # 特殊：可以用 减少1层 替代 全部移除
      if state.reduce_level_for_erase?
        state.reduce_level_for_erase
        f = false
      end
    end
    return f
  end
  
  #--------------------------------------------------------------------------
  # ● 针对 RGSS状态 和 状态对象
  #--------------------------------------------------------------------------
  alias eagle_state_ex_die die
  def die
    # 处理伤害计算
    update_state_turns_ex(7)
    if @hp > 0  # 阻止死亡
      remove_state(death_state_id)
      return 
    end
    # 死亡时保留状态
    # 对于RGSS状态
    s1 = @states.select { |sid| $data_states[sid].reserve_when_die == true } 
    s1_turns = @state_turns.select { |sid, v| s1.include?(sid) }
    s1_steps = @state_steps.select { |sid, v| s1.include?(sid) }
    # 对于状态对象
    s2 = @states_ex.select { |data| data.state.reserve_when_die == true }
    eagle_state_ex_die
    @states = s1
    @state_turns = s1_turns
    @state_steps = s1_steps
    @states_ex = s2
  end

  # 获取按优先度排序后的全部状态数组
  #  数组中的 数字 为rgss状态， 其它为 状态对象
  def get_all_states
    array = @states.uniq + @states_ex
    array = array.sort_by { |s| 
      rgss_state, data_state = STATE_EX.get_rgss_state_data_state(s)
      if data_state # 如果是状态对象
        pri = data_state.priority
        id = data_state.id
        l = data_state.level
      else
        pri = $data_states[s].priority
        id = s
        l = state_level(id)
      end
      [-pri, id, l]
    }
    array
  end
  
  # 根据标签和自动减少时机获取状态数组
  #  数组中的 数字 为rgss状态， 其它为 状态对象
  # timing → 状态的自动减少时机，nil-全部，数字-对应时机，数组-其中的全部时机
  def get_states(tag, timing=nil)
    s1 = @states.uniq.select { |sid| $data_states[sid].tag?(tag) }
    s2 = @states_ex.select { |data| data.tag?(tag) }
    (s1 + s2).select { |_s| check_state_timing?(_s, timing) }
  end
  # 获取不含标签的状态数组
  def get_states_no_tag(tag, timing=nil)
    s1 = @states.uniq.select { |sid| !$data_states[sid].tag?(tag) }
    s2 = @states_ex.select { |data| !data.tag?(tag) }
    (s1 + s2).select { |_s| check_state_timing?(_s, timing) }
  end
  # 判定指定状态是否在 timing 时执行计数减一
  def check_state_timing?(state, timing)
    return true if timing == nil
    rgss_state, data_state = STATE_EX.get_rgss_state_data_state(state)
    if data_state # 如果是状态对象
      type = data_state.count_type
    else # 默认的状态
      type = rgss_state.auto_removal_timing
    end
    if timing.is_a?(Integer)
      return true if type == timing
    elsif timing.is_a?(Array)
      return true if timing.include?(type)
    end
    return false
  end
  
  # 触发RGSS状态和状态对象的伤害计算（计数不减少）
  def trigger_state_timing(state_id=nil, timing=nil)
    states.uniq.each do |state|
      next if _check_state_id_for_trigger(state.id, state_id)
      state.timing_evals.keys.each do |t|
        if _check_state_timing_for_trigger(t, timing)
          process_state_timing_eval(state, timing)
        end
      end
    end
    @states_ex.each do |s|
      next if _check_state_id_for_trigger(s.id, state_id)
      s.timings.each do |t|
        if _check_state_timing_for_trigger(t, timing)
          s.process_timing_formula(t)
        end
      end
    end
  end
  def _check_state_id_for_trigger(cur_id, tar_id) # 不符合目标状态ID？
    (tar_id.is_a?(Integer) and tar_id != cur_id) or 
    (tar_id.is_a?(Array) and !tar_id.include?(cur_id))    
  end
  def _check_state_timing_for_trigger(cur_timing, tar_timing) # 符合目标时机？
    tar_timing == nil or
    (tar_timing.is_a?(Integer) and tar_timing == cur_timing) or
    (tar_timing.is_a?(Array) and tar_timing.include?(cur_timing))
  end
  
  # 增减状态数组中的全部状态的计数
  def add_states_count(_states, v)
    _states.each { |_state| add_state_count(_state, v) }
  end
  # 增减指定状态的计数
  #  state → 数字（RGSS状态ID）或 状态对象
  #    v   → 增加值
  def add_state_count(_state, v)
    if _state.is_a?(Integer)
      @state_turns[_state] += v
      remove_state(_state) if @state_turns[_state] <= 0
    elsif _state.is_a?(STATE_EX::Data_StateEX)
      _state.add_count(v)
      @states_ex.delete(_state) if check_state_ex_remove?(_state)
    end
  end
  
  # 移除状态数组中的全部状态
  def remove_states(_states)
    _states.each { |_state| remove_state_single(_state) }
  end
  def remove_state_single(_state)
    if _state.is_a?(Integer)
      remove_state(_state)
    elsif _state.is_a?(STATE_EX::Data_StateEX)
      @states_ex.delete(_state) if check_state_ex_remove?(_state, true)
    end
  end
  
  #--------------------------------------------------------------------------
  # ● 为 状态对象 兼容默认方法
  #--------------------------------------------------------------------------
  # 行动受到限制时的处理
  alias eagle_state_ex_on_restrict on_restrict
  def on_restrict
    eagle_state_ex_on_restrict
    @states_ex.each do |s|
      remove_state_ex(s.state.id) if s.state.remove_by_restriction
    end
  end
  
  # 战斗行动结束时的处理
  alias eagle_state_ex_on_action_end on_action_end
  def on_action_end
    # 新增：对于按行动次数计数的状态，此处要减1
    update_state_turns_ex(1)
    @last_result_added_states = @result.added_states
    eagle_state_ex_on_action_end  # 此处将 @result 中的 added_states 清空了
  end
  
  # 回合结束处理
  alias eagle_state_ex_on_turn_end on_turn_end
  def on_turn_end
    # 新增：对于按回合计数的状态，此处要减1
    update_state_turns_ex(2)
    eagle_state_ex_on_turn_end
  end
  
  # 战斗结束时解除状态
  alias eagle_state_ex_remove_battle_states remove_battle_states
  def remove_battle_states
    eagle_state_ex_remove_battle_states
    @states_ex.each do |data|
      remove_state_ex(data.state.id) if data.state.remove_at_battle_end
    end
    # 对于按战斗计数的状态，此处减1
    update_state_turns_ex(-99)
  end

  # 应用技能／物品的效果
  alias eagle_state_ex_item_apply item_apply
  def item_apply(user, item)
    eagle_state_ex_item_apply(user, item)
    if @result.missed
      # 新增：对于按攻击失误次数来计数的状态，此处减1
      user.update_state_turns_ex(5)
    end
    if @result.evaded
      # 新增：对于按成功闪避次数来计数的状态，此处减1
      update_state_turns_ex(6)
    end
  end

  # 处理伤害
  #    调用前需要设置好
  #    @result.hp_damage   @result.mp_damage 
  #    @result.hp_drain    @result.mp_drain
  alias eagle_state_ex_execute_damage execute_damage
  def execute_damage(user)
    # 提前记录下伤害值，避免在pop后被清空
    v = @result.hp_damage
    f_crit = @result.critical
    # 特别的，对于时机8，其伤害计算将覆盖技能伤害
    update_count_and_change_damage(8)
    eagle_state_ex_execute_damage(user)
    if v > 0
      # 新增：对于按造成伤害次数来计数的状态，此处减1
      user.update_state_turns_ex(3)
      # 新增：对于按受到伤害次数来计数的状态，此处减1
      update_state_turns_ex(4)
      if f_crit
        # 新增：对于按造成暴击次数来计数的状态，此处减1
        user.update_state_turns_ex(13)
        # 新增：对于按受到暴击次数来计数的状态，此处减1
        update_state_turns_ex(14)
      end
    elsif v < 0
      # 新增：对于按造成治疗次数来计数的状态，此处减1
      user.update_state_turns_ex(23)
      # 新增：对于按受到治疗次数来计数的状态，此处减1
      update_state_turns_ex(24)
    end
  end
  
  # 对于时机8，按优先级由小到大修改伤害
  def update_count_and_change_damage(timing = 8)
    array = get_all_states.reverse
    array.each do |s|
      if s.is_a?(Integer)
        # RGSS状态
        state = $data_states[s]
        # 覆盖技能伤害值
        v = state.process_timing_eval(timing, self, nil, state_level(state.id))
        @result.hp_damage = v if v
        # 如果是本次行动增加的状态，则不减1
        next if @result.added_states && @result.added_states.include?(state.id)
        if state.auto_removal_timing == timing
          @state_turns[state.id] -= 1
          remove_state(state.id) if @state_turns[state.id] == 0
        end
      else
        # Data_StateEX
        # 覆盖技能伤害值
        v = s.process_timing_formula(timing, false)
        @result.hp_damage = v if v
        s.update_count(timing, @result.added_states, false)
      end
    end
    # 删去需要移除的状态
    @states_ex.delete_if { |data| check_state_ex_remove?(data) }
  end
  
  # 受到伤害时解除状态
  alias eagle_state_ex_remove_states_by_damage remove_states_by_damage
  def remove_states_by_damage
    eagle_state_ex_remove_states_by_damage
    @states_ex.each do |data|
      if data.state.remove_by_damage && rand(100) < data.state.chance_by_damage
        remove_state_ex(data.state.id)
      end
    end
  end
  
  #--------------------------------------------------------------------------
  # ●（兼容用）读取存储的附加状态信息
  #--------------------------------------------------------------------------
  def eagle_restore_added_states
    @result.added_states = @last_result_added_states
  end
end

#==============================================================================
# ■ 不再使用RGSS的状态
#==============================================================================
if FLAG_NO_RGSS3_STATE
class Game_Battler < Game_BattlerBase
  #--------------------------------------------------------------------------
  # ● 附加状态
  #--------------------------------------------------------------------------
  def add_state(state_id)
    add_state_ex(state_id)
  end
  #--------------------------------------------------------------------------
  # ● 解除状态
  #--------------------------------------------------------------------------
  def remove_state(state_id)
    remove_state_ex(state_id)
  end
end
end
