# frozen_string_literal: true
# ==============================================================================
# Black Souls I & II — Modern PC Controls Layer for mkxp-z
# ------------------------------------------------------------------------------
# Предоставляет привычное управление с клавиатуры и мыши без изменения файлов
# данных игры (подключается как postloadScript в mkxp.json):
#   * WASD (независимо от раскладки EN/RU) + Q/E/R/F/C/Tab/Shift/Ctrl
#   * Прямой ввод текста с клавиатуры (RU/EN/цифры, Backspace, Ctrl+V, Enter)
#     на экране ввода имени (BS1 CAO::NameInput и BS2 Window_NameInput)
#   * Прямой ввод цифр 0-9 (верхний ряд и Numpad) во всех числовых окнах:
#     Window_NumberInput, Window_ShopNumber, Window_ItemSynthesisNumber и
#     BS2 Window_IKInput (склад предметов)
#   * Полноценная поддержка мыши: меню, списки, диалоги, сейвы, бой (клик прямо
#     по спрайтам врагов с учётом Z-порядка и альфа-канала), карта (A* с 8
#     направлениями и поддержкой мостов KURE::RegionPass, авто-взаимодействие
#     с NPC/кострами/сундуками/предметами, ПКМ — меню/назад)
#   * F3 — встроенная подсказка по управлению с настоящей паузой игры
# ==============================================================================

return if defined?(BSControls) && BSControls.const_defined?(:LOADED)

module BSControls
  LOADED = true
  # --------------------------------------------------------------------------
  # SDL2 Scancodes (физические клавиши — работают в любой раскладке EN/RU)
  # --------------------------------------------------------------------------
  unless const_defined?(:SC_A)
    SC_A            = 0x04
    SC_B            = 0x05
    SC_C            = 0x06
    SC_D            = 0x07
    SC_E            = 0x08
    SC_F            = 0x09
    SC_G            = 0x0A
    SC_Q            = 0x14
    SC_R            = 0x15
    SC_S            = 0x16
    SC_V            = 0x19
    SC_W            = 0x1A
    SC_X            = 0x1B
    SC_Z            = 0x1D

    SC_N1           = 0x1E
    SC_N2           = 0x1F
    SC_N3           = 0x20
    SC_N4           = 0x21
    SC_N5           = 0x22
    SC_N6           = 0x23
    SC_N7           = 0x24
    SC_N8           = 0x25
    SC_N9           = 0x26
    SC_N0           = 0x27

    SC_RETURN       = 0x28
    SC_ESCAPE       = 0x29
    SC_BACKSPACE    = 0x2A
    SC_TAB          = 0x2B
    SC_SPACE        = 0x2C
    SC_MINUS        = 0x2D
    SC_EQUALS       = 0x2E
    SC_F3           = 0x3C
    SC_INSERT       = 0x49
    SC_PAGEUP       = 0x4B
    SC_DELETE       = 0x4C
    SC_PAGEDOWN     = 0x4E
    SC_RIGHT        = 0x4F
    SC_LEFT         = 0x50
    SC_DOWN         = 0x51
    SC_UP           = 0x52

    SC_KP_MINUS     = 0x56
    SC_KP_PLUS      = 0x57
    SC_KP_ENTER     = 0x58
    SC_KP_1         = 0x59
    SC_KP_2         = 0x5A
    SC_KP_3         = 0x5B
    SC_KP_4         = 0x5C
    SC_KP_5         = 0x5D
    SC_KP_6         = 0x5E
    SC_KP_7         = 0x5F
    SC_KP_8         = 0x60
    SC_KP_9         = 0x61
    SC_KP_0         = 0x62

    SC_LCTRL        = 0xE0
    SC_LSHIFT       = 0xE1
    SC_LALT         = 0xE2
    SC_RCTRL        = 0xE4
    SC_RSHIFT       = 0xE5
    SC_RALT         = 0xE6

    DIGIT_SCANCODES = {
      SC_N0 => 0, SC_N1 => 1, SC_N2 => 2, SC_N3 => 3, SC_N4 => 4,
      SC_N5 => 5, SC_N6 => 6, SC_N7 => 7, SC_N8 => 8, SC_N9 => 9,
      SC_KP_0 => 0, SC_KP_1 => 1, SC_KP_2 => 2, SC_KP_3 => 3, SC_KP_4 => 4,
      SC_KP_5 => 5, SC_KP_6 => 6, SC_KP_7 => 7, SC_KP_8 => 8, SC_KP_9 => 9
    }.freeze

    TRACKED_RAW_KEYS = [
      SC_F3, SC_BACKSPACE, SC_DELETE, SC_RETURN, SC_KP_ENTER, SC_ESCAPE,
      SC_V, SC_R, SC_MINUS, SC_EQUALS, SC_KP_MINUS, SC_KP_PLUS,
      *DIGIT_SCANCODES.keys
    ].freeze

    NUMPAD_CONFLICTS = [SC_KP_0, SC_KP_2, SC_KP_4, SC_KP_6, SC_KP_8].freeze

    # Бесконфликтная раскладка RGSS3 -> SDL2 scancodes
    KEYMAP = {
      UP:    [SC_W, SC_UP, SC_KP_8].freeze,
      DOWN:  [SC_S, SC_DOWN, SC_KP_2].freeze,
      LEFT:  [SC_A, SC_LEFT, SC_KP_4].freeze,
      RIGHT: [SC_D, SC_RIGHT, SC_KP_6].freeze,
      C:     [SC_E, SC_SPACE, SC_RETURN, SC_KP_ENTER, SC_Z].freeze,
      B:     [SC_ESCAPE, SC_TAB, SC_BACKSPACE, SC_X, SC_INSERT, SC_KP_0].freeze,
      A:     [SC_LSHIFT, SC_RSHIFT].freeze,
      SHIFT: [SC_LSHIFT, SC_RSHIFT].freeze,
      L:     [SC_Q, SC_PAGEUP].freeze,
      R:     [SC_R, SC_PAGEDOWN].freeze,
      X:     [SC_F].freeze, # BS2: магазин конфет / разговор с Прикетт (было A)
      Y:     [SC_G].freeze, # доп. кнопка Y (было S)
      Z:     [SC_C].freeze, # BS1/BS2: переключение окна синтеза / склада (было D)
      CTRL:  [SC_LCTRL, SC_RCTRL].freeze,
      ALT:   [SC_LALT, SC_RALT].freeze
    }.freeze

    # Нативные клавиши mkxp-z, которые нельзя пропускать в :X/:Y/:Z/:R,
    # иначе WASD будет одновременно вызывать старые RPG Maker действия.
    ORIG_CONFLICTS = {
      R: [SC_W].freeze,
      X: [SC_A].freeze,
      Y: [SC_S].freeze,
      Z: [SC_D].freeze
    }.freeze

    MANAGED_BUTTONS = KEYMAP.keys.freeze

    # Приведение символов, констант Input::* и целочисленных кодов из событий (cmd 111)
    norm = {
      DOWN: :DOWN,   2  => :DOWN,
      LEFT: :LEFT,   4  => :LEFT,
      RIGHT: :RIGHT, 6  => :RIGHT,
      UP: :UP,       8  => :UP,
      A: :A,         11 => :A,
      B: :B,         12 => :B,
      C: :C,         13 => :C,
      X: :X,         14 => :X,
      Y: :Y,         15 => :Y,
      Z: :Z,         16 => :Z,
      L: :L,         17 => :L,
      R: :R,         18 => :R,
      SHIFT: :SHIFT, 21 => :SHIFT,
      CTRL: :CTRL,   22 => :CTRL,
      ALT: :ALT,     23 => :ALT
    }
    MANAGED_BUTTONS.each do |sym|
      norm[Input.const_get(sym)] = sym if Input.const_defined?(sym)
    end
    NORMALIZE = norm.freeze

    REPEAT_DELAY    = 23
    REPEAT_INTERVAL = 6
    TEXT_REP_DELAY  = 18
    TEXT_REP_INT    = 3
  end

  class << self
    attr_reader :mouse_x, :mouse_y, :scroll_v, :frame_tick

    def reset_state!
      @press ||= {}
      @prev_press ||= {}
      @count ||= {}
      @dir_stamp = { UP: 0, DOWN: 0, LEFT: 0, RIGHT: 0 }
      @frame_tick = 0
      @raw_curr = []
      @raw_count = {}
      @mouse_x = 0
      @mouse_y = 0
      @last_mouse_x = -1
      @last_mouse_y = -1
      @mouse_moved = false
      @mouse_in_window = false
      @m_left = false
      @m_left_prev = false
      @m_left_trigger = false
      @m_left_hold = 0
      @m_right = false
      @m_right_prev = false
      @m_right_trigger = false
      @m_middle = false
      @m_x1 = false
      @m_x2 = false
      @scroll_v = 0
      @text_capture = false
      @digit_capture_frame = -1
      @button_guards = {}
      @help_overlay.dispose if @help_overlay
      @help_overlay = nil
      @help_visible = false
      @cursor_enabled = false

      MANAGED_BUTTONS.each do |b|
        @press[b]      = false
        @prev_press[b] = false
        @count[b]      = 0
      end
      Input.text_input = false if Input.respond_to?(:text_input=)
    end

    def normalize(key)
      NORMALIZE[key]
    end

    def text_capture=(flag)
      flag = !!flag
      return if @text_capture == flag
      @text_capture = flag
      if !flag
        # Не даём зажатым Esc/Enter/ПКМ протечь в предыдущую сцену при закрытии Scene_Name
        guard_button_until_release!(:B)
        guard_button_until_release!(:C)
      end
      if Input.respond_to?(:text_input=)
        Input.text_input = flag
        Input.gets if flag && Input.respond_to?(:gets)
      end
    end

    def text_capture_active?
      @text_capture
    end

    def mark_digit_capture!
      @digit_capture_frame = @frame_tick
    end

    def digit_capture_active?
      @digit_capture_frame >= @frame_tick - 1 && @frame_tick > 0
    end

    def guard_button_until_release!(sym)
      @button_guards[sym] = true
    end

    def help_visible?
      @help_visible
    end

    def mouse_in_window?
      @mouse_in_window
    end

    def mouse_in_screen?
      @mouse_in_window &&
        @mouse_x >= 0 && @mouse_y >= 0 &&
        @mouse_x < Graphics.width && @mouse_y < Graphics.height
    end

    def mouse_moved?
      @mouse_moved && @mouse_in_window
    end

    def mouse_left_down?
      @m_left
    end

    def mouse_left_trigger?
      @m_left_trigger
    end

    def mouse_left_hold_frames
      @m_left_hold
    end

    def consume_mouse_left!
      @m_left_trigger = false
    end

    def mouse_right_down?
      @m_right
    end

    def mouse_right_trigger?
      @m_right_trigger
    end

    def consume_mouse_right!
      @m_right_trigger = false
    end

    def consume_scroll_v
      v = @scroll_v
      @scroll_v = 0
      v
    end

    def raw_down?(sc)
      v = @raw_curr[sc]
      !!(v && v != 0)
    end

    def raw_trigger?(sc)
      (@raw_count[sc] || 0) == 1
    end

    def raw_repeat?(sc, delay = TEXT_REP_DELAY, interval = TEXT_REP_INT)
      c = @raw_count[sc] || 0
      c == 1 || (c >= delay && ((c - delay) % interval) == 0)
    end

    def ctrl_down?
      raw_down?(SC_LCTRL) || raw_down?(SC_RCTRL)
    end

    def shift_down?
      raw_down?(SC_LSHIFT) || raw_down?(SC_RSHIFT)
    end

    def alt_down?
      raw_down?(SC_LALT) || raw_down?(SC_RALT)
    end

    def enter_trigger?
      !alt_down? && (raw_trigger?(SC_RETURN) || raw_trigger?(SC_KP_ENTER))
    end

    def enter_down?
      !alt_down? && (raw_down?(SC_RETURN) || raw_down?(SC_KP_ENTER))
    end

    def escape_trigger?
      raw_trigger?(SC_ESCAPE)
    end

    def triggered_digit
      DIGIT_SCANCODES.each do |sc, digit|
        return digit if raw_trigger?(sc)
      end
      nil
    end

    def ensure_cursor_visible!
      return if @cursor_enabled
      @cursor_enabled = true
      Graphics.show_cursor = true if Graphics.respond_to?(:show_cursor=)
    end

    def update
      ensure_cursor_visible!
      @frame_tick += 1

      # Защита от F12 (RGSSReset): если спрайт подсказки уничтожен движком, сбрасываем флаг
      if @help_visible && (!@help_overlay || @help_overlay.disposed?)
        @help_visible = false
        @help_overlay = nil
      end

      # Защита: если сцена сменилась и больше не Scene_Name, выключаем text_capture
      if @text_capture && defined?(SceneManager) && SceneManager.scene &&
         !SceneManager.scene.is_a?(Scene_Name)
        self.text_capture = false
      end

      # 1. Снимаем сырые состояния клавиш один раз за кадр
      raw = Input.respond_to?(:raw_key_states) ? Input.raw_key_states : nil
      @raw_curr = raw || []

      TRACKED_RAW_KEYS.each { |sc| track_raw_key(sc) }

      # 2. Состояние мыши
      @mouse_in_window = if Input.respond_to?(:mouse_in_window?)
                           Input.mouse_in_window?
                         elsif Input.respond_to?(:mouse_in_window)
                           Input.mouse_in_window
                         else
                           true
                         end

      mx = Input.respond_to?(:mouse_x) ? Input.mouse_x.to_i : 0
      my = Input.respond_to?(:mouse_y) ? Input.mouse_y.to_i : 0
      if @last_mouse_x < 0
        @last_mouse_x = mx
        @last_mouse_y = my
        @mouse_moved = false
      else
        @mouse_moved = (mx != @mouse_x || my != @mouse_y)
        @last_mouse_x = @mouse_x
        @last_mouse_y = @mouse_y
      end
      @mouse_x = mx
      @mouse_y = my

      @m_left_prev  = @m_left
      @m_right_prev = @m_right
      if @mouse_in_window
        @m_left   = defined?(Input::MOUSELEFT)   ? !!Input.bs_orig_press?(Input::MOUSELEFT)   : false
        @m_right  = defined?(Input::MOUSERIGHT)  ? !!Input.bs_orig_press?(Input::MOUSERIGHT)  : false
        @m_middle = defined?(Input::MOUSEMIDDLE) ? !!Input.bs_orig_press?(Input::MOUSEMIDDLE) : false
        @m_x1     = defined?(Input::MOUSEX1)     ? !!Input.bs_orig_press?(Input::MOUSEX1)     : false
        @m_x2     = defined?(Input::MOUSEX2)     ? !!Input.bs_orig_press?(Input::MOUSEX2)     : false
        @scroll_v = Input.respond_to?(:scroll_v) ? Input.scroll_v.to_i : 0
      else
        @m_left   = false
        @m_right  = false
        @m_middle = false
        @m_x1     = false
        @m_x2     = false
        @scroll_v = 0
      end

      @m_left_trigger  = @m_left && !@m_left_prev
      @m_right_trigger = @m_right && !@m_right_prev
      @m_left_hold     = @m_left ? (@m_left_hold + 1) : 0

      # 3. Переключение подсказки по управлению (F3)
      help_just_closed = false
      if raw_trigger?(SC_F3) && !@text_capture
        if @help_visible
          hide_help_overlay
          help_just_closed = true
        else
          show_help_overlay
        end
      elsif @help_visible
        if raw_trigger?(SC_ESCAPE) || @m_left_trigger || @m_right_trigger
          hide_help_overlay
          help_just_closed = true
          guard_button_until_release!(:B)
          @m_left_trigger  = false
          @m_right_trigger = false
        end
      end

      # 4. Вычисляем виртуальные кнопки RGSS3
      suppress_all   = @text_capture || @help_visible || help_just_closed
      suppress_digit = digit_capture_active?

      MANAGED_BUTTONS.each do |sym|
        @prev_press[sym] = @press[sym]
        if @button_guards[sym]
          # Проверяем физическое состояние БЕЗ suppress_digit, чтобы блок не спадал,
          # пока игрок ещё держит ПКМ/Backspace/Esc после закрытия числового окна!
          still_held = compute_button_state(sym, false)
          if still_held
            pressed = false
          else
            @button_guards.delete(sym)
            pressed = false
          end
        else
          pressed = suppress_all ? false : compute_button_state(sym, suppress_digit)
        end

        @press[sym] = pressed
        if pressed
          @count[sym] += 1
          if @count[sym] == 1 && @dir_stamp.key?(sym)
            @dir_stamp[sym] = @frame_tick
          end
        else
          @count[sym] = 0
        end
      end
    end

    def press?(sym)
      !!@press[sym]
    end

    def trigger?(sym)
      @count[sym] == 1
    end

    def repeat?(sym)
      c = @count[sym] || 0
      c == 1 || (c >= REPEAT_DELAY && ((c - REPEAT_DELAY) % REPEAT_INTERVAL) == 0)
    end

    def release?(sym)
      !@press[sym] && !!@prev_press[sym]
    end

    def dir4
      return 0 if @text_capture || @help_visible
      best_dir   = 0
      best_stamp = -1
      # Если зажаты противоположные — побеждает нажатая позже (единое правило с dir8)
      if @press[:DOWN] && (!@press[:UP] || @dir_stamp[:DOWN] >= @dir_stamp[:UP])
        if @dir_stamp[:DOWN] >= best_stamp
          best_stamp = @dir_stamp[:DOWN]
          best_dir   = 2
        end
      end
      if @press[:UP] && (!@press[:DOWN] || @dir_stamp[:UP] > @dir_stamp[:DOWN])
        if @dir_stamp[:UP] >= best_stamp
          best_stamp = @dir_stamp[:UP]
          best_dir   = 8
        end
      end
      if @press[:LEFT] && (!@press[:RIGHT] || @dir_stamp[:LEFT] > @dir_stamp[:RIGHT])
        if @dir_stamp[:LEFT] >= best_stamp
          best_stamp = @dir_stamp[:LEFT]
          best_dir   = 4
        end
      end
      if @press[:RIGHT] && (!@press[:LEFT] || @dir_stamp[:RIGHT] >= @dir_stamp[:LEFT])
        if @dir_stamp[:RIGHT] >= best_stamp
          best_stamp = @dir_stamp[:RIGHT]
          best_dir   = 6
        end
      end
      best_dir
    end

    def dir8
      return 0 if @text_capture || @help_visible
      vert = 0
      if @press[:DOWN] && @press[:UP]
        vert = @dir_stamp[:DOWN] >= @dir_stamp[:UP] ? -1 : 1
      elsif @press[:DOWN]
        vert = -1
      elsif @press[:UP]
        vert = 1
      end

      horz = 0
      if @press[:LEFT] && @press[:RIGHT]
        horz = @dir_stamp[:RIGHT] >= @dir_stamp[:LEFT] ? 1 : -1
      elsif @press[:RIGHT]
        horz = 1
      elsif @press[:LEFT]
        horz = -1
      end

      return 0 if vert == 0 && horz == 0
      case vert
      when 1
        horz < 0 ? 7 : (horz > 0 ? 9 : 8)
      when -1
        horz < 0 ? 1 : (horz > 0 ? 3 : 2)
      else
        horz < 0 ? 4 : 6
      end
    end

    def show_help_overlay
      @help_overlay ||= HelpOverlay.new
      @help_overlay.show
      @help_visible = true
      Sound.play_cursor if defined?(Sound)
    end

    def hide_help_overlay
      @help_overlay.hide if @help_overlay
      @help_visible = false
      Sound.play_cancel if defined?(Sound)
    end

    private

    def track_raw_key(sc)
      if raw_down?(sc)
        @raw_count[sc] = (@raw_count[sc] || 0) + 1
      else
        @raw_count[sc] = 0
      end
    end

    def compute_button_state(sym, suppress_digit)
      # 1. Физические сканкоды нашей ПК-раскладки
      codes = KEYMAP[sym]
      if codes
        codes.each do |sc|
          if suppress_digit
            next if sc == SC_BACKSPACE
            next if NUMPAD_CONFLICTS.include?(sc)
          end
          # Alt+Enter предназначен для полноэкранного режима (anyAltToggleFS), не для :C
          if (sc == SC_RETURN || sc == SC_KP_ENTER) && alt_down?
            next
          end
          return true if raw_down?(sc)
        end
      end

      # 2. Удобные привязки мыши
      case sym
      when :B
        return true if @m_right && !suppress_digit
      when :L
        return true if @m_x1
      when :R
        return true if @m_x2
      when :CTRL
        return true if @m_middle
      end

      # 3. Прозрачная совместимость с геймпадом / F1-биндингами без конфликта WASD и Alt+Enter
      conflicts = ORIG_CONFLICTS[sym]
      if conflicts && conflicts.any? { |sc| raw_down?(sc) }
        return false
      end
      if sym == :C && alt_down? && (raw_down?(SC_RETURN) || raw_down?(SC_KP_ENTER))
        return false
      end
      if suppress_digit && (sym == :B || sym == :UP || sym == :DOWN || sym == :LEFT || sym == :RIGHT)
        return false if raw_down?(SC_BACKSPACE) || NUMPAD_CONFLICTS.any? { |sc| raw_down?(sc) }
      end
      !!Input.bs_orig_press?(sym)
    end
  end

  # --------------------------------------------------------------------------
  # Всплывающая подсказка по управлению (F3) — рисуется 1 раз и ставит игру на паузу
  # --------------------------------------------------------------------------
  class HelpOverlay
    LINES = [
      'Управление — ПАУЗА (F3 / Esc / клик — закрыть)',
      :divider,
      'W A S D / Стрелки       Движение (8 направл.) и выбор',
      'E / Пробел / Enter / Z  Действие / Подтвердить',
      'Esc / Tab / ПКМ / X     Меню / Отмена / Назад',
      'Shift                   Бег / Ускорение боя / Хранилище навыков',
      'Q / R  (PgUp / PgDn)    Пред./След. герой, Q — скрыть текст',
      'F / C                   Доп. кнопки (конфеты/Прикетт, синтез/склад)',
      'Ctrl / СКМ (колёсико)   Быстрая промотка диалогов',
      :divider,
      'Мышь: ЛКМ — идти к точке / NPC / выбрать пункт / диалог',
      '      Колёсико — прокрутка списков и изменение чисел',
      'Ввод имени и чисел: печатайте прямо с клавиатуры (RU/EN, 0-9)',
      '      Backspace — стереть, Ctrl+V — вставить, Enter — ОК'
    ].freeze

    def initialize
      @sprite = nil
    end

    def show
      ensure_sprite
      @sprite.visible = true
    end

    def hide
      @sprite.visible = false if @sprite && !@sprite.disposed?
    end

    def disposed?
      @sprite.nil? || @sprite.disposed?
    end

    def dispose
      return unless @sprite && !@sprite.disposed?
      @sprite.bitmap.dispose if @sprite.bitmap && !@sprite.bitmap.disposed?
      @sprite.dispose
      @sprite = nil
    end

    private

    def ensure_sprite
      return if @sprite && !@sprite.disposed?
      w = [Graphics.width - 24, 520].min
      row_h = 20
      h = LINES.size * row_h + 24
      bmp = Bitmap.new(w, h)
      bmp.fill_rect(0, 0, w, h, Color.new(12, 12, 18, 232))
      border = Color.new(190, 175, 130, 220)
      div_col = Color.new(190, 175, 130, 140)
      bmp.fill_rect(0, 0, w, 2, border)
      bmp.fill_rect(0, h - 2, w, 2, border)
      bmp.fill_rect(0, 0, 2, h, border)
      bmp.fill_rect(w - 2, 0, 2, h, border)

      bmp.font.size = 15
      bmp.font.outline = true
      LINES.each_with_index do |line, i|
        y = 10 + i * row_h
        if line == :divider
          bmp.fill_rect(14, y + row_h / 2, w - 28, 1, div_col)
        else
          bmp.font.color = i == 0 ? Color.new(255, 228, 150) : Color.new(238, 238, 238)
          bmp.draw_text(12, y, w - 24, row_h, line, i == 0 ? 1 : 0)
        end
      end

      @sprite = Sprite.new
      @sprite.bitmap = bmp
      @sprite.x = (Graphics.width - w) / 2
      @sprite.y = (Graphics.height - h) / 2
      @sprite.z = 9999
      @sprite.visible = false
    end
  end

  # --------------------------------------------------------------------------
  # Компактная строка-подсказка (опционально с кликабельной кнопкой [OK])
  # --------------------------------------------------------------------------
  class HintBar
    HEIGHT = 22

    def initialize(text, y: nil, ok_button: false)
      w = Graphics.width
      h = HEIGHT
      bmp = Bitmap.new(w, h)
      bmp.fill_rect(0, 0, w, h, Color.new(10, 10, 16, 200))
      bmp.fill_rect(0, 0, w, 1, Color.new(180, 165, 120, 160))
      bmp.fill_rect(0, h - 1, w, 1, Color.new(180, 165, 120, 110))
      bmp.font.size = 13
      bmp.font.outline = true
      bmp.font.color = Color.new(245, 235, 195)

      @ok_rect = nil
      if ok_button
        btn_w = 54
        btn_x = w - btn_w - 6
        @ok_rect = Rect.new(btn_x, 2, btn_w, h - 4)
        bmp.fill_rect(@ok_rect, Color.new(60, 88, 60, 230))
        border = Color.new(210, 200, 145, 220)
        bmp.fill_rect(btn_x, 2, btn_w, 1, border)
        bmp.fill_rect(btn_x, h - 3, btn_w, 1, border)
        bmp.fill_rect(btn_x, 2, 1, h - 4, border)
        bmp.fill_rect(btn_x + btn_w - 1, 2, 1, h - 4, border)
        bmp.draw_text(6, 2, btn_x - 10, 18, text, 1)
        bmp.font.color = Color.new(255, 250, 220)
        bmp.draw_text(@ok_rect, 'OK', 1)
      else
        bmp.draw_text(6, 2, w - 12, 18, text, 1)
      end

      @sprite = Sprite.new
      @sprite.bitmap = bmp
      @sprite.x = 0
      @sprite.y = y.nil? ? (Graphics.height - h) : y
      @sprite.z = 9500
    end

    def y=(val)
      @sprite.y = val if @sprite && !@sprite.disposed?
    end

    def visible=(v)
      @sprite.visible = v if @sprite && !@sprite.disposed?
    end

    def ok_hit?(mx, my)
      return false unless @ok_rect && @sprite && !@sprite.disposed? && @sprite.visible
      rx = @sprite.x + @ok_rect.x
      ry = @sprite.y + @ok_rect.y
      mx >= rx && mx < rx + @ok_rect.width && my >= ry && my < ry + @ok_rect.height
    end

    def dispose
      return unless @sprite && !@sprite.disposed?
      @sprite.bitmap.dispose if @sprite.bitmap && !@sprite.bitmap.disposed?
      @sprite.dispose
      @sprite = nil
    end
  end

  reset_state!
end

# ==============================================================================
# 1. Прослойка модуля Input + пауза F3 в Scene_Base + сброс при F12 в SceneManager
# ==============================================================================
module Input
  class << self
    unless method_defined?(:bs_orig_update)
      alias bs_orig_update   update
      alias bs_orig_press?   press?
      alias bs_orig_trigger? trigger?
      alias bs_orig_repeat?  repeat?
      alias bs_orig_dir4     dir4
      alias bs_orig_dir8     dir8
      alias bs_orig_release? release? if method_defined?(:release?)
    end

    def update
      bs_orig_update
      BSControls.update
    end

    def press?(key)
      sym = BSControls.normalize(key)
      sym ? BSControls.press?(sym) : bs_orig_press?(key)
    end

    def trigger?(key)
      sym = BSControls.normalize(key)
      sym ? BSControls.trigger?(sym) : bs_orig_trigger?(key)
    end

    def repeat?(key)
      sym = BSControls.normalize(key)
      sym ? BSControls.repeat?(sym) : bs_orig_repeat?(key)
    end

    if method_defined?(:bs_orig_release?)
      def release?(key)
        sym = BSControls.normalize(key)
        sym ? BSControls.release?(sym) : bs_orig_release?(key)
      end
    end

    def dir4
      BSControls.dir4
    end

    def dir8
      BSControls.dir8
    end
  end
end

module SceneManager
  class << self
    unless method_defined?(:bs_orig_run)
      alias bs_orig_run run
    end

    def run
      BSControls.reset_state!
      bs_orig_run
    ensure
      BSControls.reset_state!
    end
  end
end

class Scene_Base
  unless method_defined?(:bs_orig_update_basic)
    alias bs_orig_update_basic update_basic
  end

  def update_basic
    bs_orig_update_basic
    # Настоящая пауза, пока открыта подсказка F3 (ATB и враги на карте не тикают)
    while BSControls.help_visible?
      Graphics.update
      Input.update
    end
  end
end

# ==============================================================================
# 2. Ввод имени прямо с клавиатуры (RU/EN/символы) + мышь (BS1 и BS2)
# ==============================================================================
class Scene_Name
  unless method_defined?(:bs_orig_start)
    alias bs_orig_start      start
    alias bs_orig_post_start post_start
    alias bs_orig_update     update
    alias bs_orig_terminate  terminate
  end

  def start
    bs_orig_start
    BSControls.text_capture = true
    @bs_enter_guard = BSControls.enter_down?
    @bs_name_hint = BSControls::HintBar.new(
      'Печатайте с клавиатуры • Backspace — стереть • Ctrl+V — вставить • Enter — Готово'
    )
    Input.gets if Input.respond_to?(:gets)
  end

  def post_start
    bs_orig_post_start
    # Сбрасываем символы, которые могли успеть попасть в SDL_TEXTINPUT за 10 кадров fade-in
    Input.gets if Input.respond_to?(:gets)
    @bs_enter_guard = BSControls.enter_down?
  end

  def terminate
    BSControls.text_capture = false
    @bs_name_hint.dispose if @bs_name_hint
    @bs_name_hint = nil
    bs_orig_terminate
  end

  def update
    bs_orig_update
    bs_update_name_keyboard
    return if scene_changing?
    bs_update_name_mouse
  end

  private

  def bs_update_name_keyboard
    if @bs_enter_guard
      @bs_enter_guard = false unless BSControls.enter_down?
    end

    # Ctrl+V — вставка из буфера обмена
    if BSControls.ctrl_down? && BSControls.raw_trigger?(BSControls::SC_V)
      if Input.respond_to?(:clipboard)
        bs_insert_text(Input.clipboard.to_s)
      end
      Input.gets if Input.respond_to?(:gets)
      return
    end

    # Ctrl+R — вернуть имя по умолчанию
    if BSControls.ctrl_down? && BSControls.raw_trigger?(BSControls::SC_R)
      Sound.play_cancel
      @edit_window.restore_default
      Input.gets if Input.respond_to?(:gets)
      return
    end

    # Ctrl+Backspace или Delete — полностью очистить имя
    if (BSControls.ctrl_down? && BSControls.raw_trigger?(BSControls::SC_BACKSPACE)) ||
       BSControls.raw_trigger?(BSControls::SC_DELETE)
      cleared = false
      cleared = true while @edit_window.back
      Sound.play_cancel if cleared
      Input.gets if Input.respond_to?(:gets)
      return
    end

    # Backspace — удалить один символ (с быстрым автоповтором)
    if BSControls.raw_repeat?(BSControls::SC_BACKSPACE)
      Sound.play_cancel if @edit_window.back
    end

    # Enter / NumEnter — подтвердить имя (Alt+Enter не считается подтверждением)
    if !@bs_enter_guard && BSControls.enter_trigger?
      bs_confirm_name
      return
    end

    # Esc — отмена, если игра её разрешает (не стирая уже набранное имя)
    if BSControls.escape_trigger?
      if defined?(CAO::NameInput) && respond_to?(:on_name_cancel)
        on_name_cancel
      else
        Sound.play_buzzer
      end
      return
    end

    # Принимаем набранные символы напрямую от SDL_TEXTINPUT (RU/EN/JP/AltGr)
    return unless Input.respond_to?(:gets)
    typed = Input.gets
    return if typed.nil? || typed.empty?
    # Блокируем только Ctrl и левый Alt, чтобы не ломать AltGr (SC_RALT) на Linux
    return if BSControls.ctrl_down? || BSControls.raw_down?(BSControls::SC_LALT)
    bs_insert_text(typed)
  end

  def bs_insert_text(str)
    str = str.dup.force_encoding(Encoding::UTF_8).scrub('')
    added = false
    overflow = false
    str.each_char do |ch|
      next if ch.ord < 0x20 || ch.ord == 0x7F
      if @edit_window.add(ch)
        added = true
      else
        overflow = true
        break
      end
    end
    if added
      Sound.play_cursor
    elsif overflow
      Sound.play_buzzer
    end
  end

  def bs_confirm_name
    if defined?(CAO::NameInput) && respond_to?(:on_name_ok)
      on_name_ok
    elsif @input_window && @input_window.respond_to?(:on_name_ok)
      @input_window.on_name_ok
    else
      if @edit_window.name.empty?
        if @edit_window.restore_default
          Sound.play_ok
        else
          Sound.play_buzzer
        end
      else
        Sound.play_ok
        on_input_ok
      end
    end
  end

  def bs_update_name_mouse
    return unless BSControls.mouse_in_window?

    # ПКМ — удалить один символ
    if BSControls.mouse_right_trigger?
      BSControls.consume_mouse_right!
      Sound.play_cancel if @edit_window.back
      return
    end

    return unless BSControls.mouse_moved? || BSControls.mouse_left_trigger?

    if defined?(CAO::NameInput) && @command_window
      bs_update_name_mouse_bs1
    elsif @input_window
      bs_update_name_mouse_bs2
    end
  end

  # BS1 (CAO::NameInput): клик/наведение работает одновременно на меню слева и на сетку букв
  def bs_update_name_mouse_bs1
    cmd_idx = @command_window.bs_hit_test_index
    if cmd_idx && CAO::NameInput::COMMANDS[cmd_idx] && CAO::NameInput::COMMANDS[cmd_idx][1]
      if BSControls.mouse_moved? && (@command_window.index != cmd_idx || !@command_window.active)
        @input_window.deactivate
        @input_window.unselect
        @command_window.activate
        @command_window.select(cmd_idx)
        Sound.play_cursor
      end
      if BSControls.mouse_left_trigger?
        BSControls.consume_mouse_left!
        @input_window.deactivate
        @input_window.unselect
        @command_window.activate
        @command_window.select(cmd_idx)
        @command_window.process_ok
      end
      return
    end

    grid_idx = @input_window.bs_hit_test_index
    if grid_idx && !@input_window.char_table[grid_idx].to_s.empty?
      if BSControls.mouse_moved? && (@input_window.index != grid_idx || !@input_window.active)
        @command_window.deactivate
        @command_window.unselect
        @input_window.activate
        @input_window.select(grid_idx)
        Sound.play_cursor
      end
      if BSControls.mouse_left_trigger?
        BSControls.consume_mouse_left!
        @command_window.deactivate
        @command_window.unselect
        @input_window.activate
        @input_window.select(grid_idx)
        @input_window.process_ok
      end
    end
  end

  # BS2 (стандартный Window_NameInput — 90 ячеек)
  def bs_update_name_mouse_bs2
    idx = @input_window.bs_hit_test_index(90)
    return unless idx
    if BSControls.mouse_moved? && @input_window.index != idx
      @input_window.instance_variable_set(:@index, idx)
      @input_window.update_cursor
      Sound.play_cursor
    end
    if BSControls.mouse_left_trigger?
      BSControls.consume_mouse_left!
      @input_window.instance_variable_set(:@index, idx)
      @input_window.update_cursor
      @input_window.process_ok
    end
  end
end

# Отключаем общий авто-обработчик мыши на окнах Scene_Name (ими управляет Scene_Name)
class Window_NameInput
  def bs_auto_mouse?
    false
  end
end

if defined?(Window_NameCommand)
  class Window_NameCommand
    def bs_auto_mouse?
      false
    end
  end
end

# ==============================================================================
# 3. Ввод чисел прямо с клавиатуры 0-9 / Numpad + мышь (с кнопкой [OK])
# ==============================================================================
class Window_NumberInput
  unless method_defined?(:bs_orig_start)
    alias bs_orig_start      start
    alias bs_orig_update     update
    alias bs_orig_process_ok process_ok
    alias bs_orig_refresh    refresh
    alias bs_orig_dispose    dispose
  end

  def start
    @bs_num_typing = false
    @bs_num_wait_release = BSControls.mouse_left_down?
    BSControls.mark_digit_capture!
    bs_orig_start
    hint_y = (@message_window && @message_window.y < Graphics.height / 2) ?
      (Graphics.height - BSControls::HintBar::HEIGHT) : 0
    @bs_num_hint ||= BSControls::HintBar.new(
      'Цифры 0-9 с клавиатуры • Backspace — стереть • Колёсико — +/- • Enter — ОК',
      y: hint_y,
      ok_button: true
    )
    @bs_num_hint.y = hint_y
    @bs_num_hint.visible = true
  end

  def dispose
    @bs_num_hint.dispose if @bs_num_hint
    @bs_num_hint = nil
    bs_orig_dispose
  end

  def refresh
    if @bs_num_typing
      # Во время набора многозначного числа не зажимаем снизу @@min (BS2 124),
      # чтобы ввод "55" при min=10 не превращался в "10" после первой цифры "5".
      if self.class.class_variable_defined?(:@@max)
        max_v = self.class.class_variable_get(:@@max)
        @number = max_v if max_v && @number > max_v
      end
      if respond_to?(:refresh_unmodified)
        refresh_unmodified
      else
        bs_orig_refresh
      end
    else
      bs_orig_refresh
    end
  end

  def process_ok
    # Всегда гарантируем кламп по @@min/@@max (BS2 124), даже если игрок двигал стрелки до Enter
    @bs_num_typing = false
    if self.class.class_variable_defined?(:@@min)
      min_v = self.class.class_variable_get(:@@min)
      @number = min_v if min_v && @number < min_v
    end
    if self.class.class_variable_defined?(:@@max)
      max_v = self.class.class_variable_get(:@@max)
      @number = max_v if max_v && @number > max_v
    end
    @bs_num_hint.visible = false if @bs_num_hint
    BSControls.guard_button_until_release!(:B)
    bs_orig_process_ok
  end

  def update
    if active
      BSControls.mark_digit_capture!
      if open?
        bs_update_digit_keyboard
        bs_update_digit_mouse
      end
    elsif @bs_num_hint
      @bs_num_hint.visible = false
    end
    bs_orig_update
  end

  private

  def bs_update_digit_keyboard
    return if BSControls.help_visible?

    if Input.repeat?(:LEFT) || Input.repeat?(:RIGHT) || Input.repeat?(:UP) || Input.repeat?(:DOWN)
      @bs_num_typing = false
    end

    digit = BSControls.triggered_digit
    if digit
      max_limit = (10 ** @digits_max) - 1
      if !@bs_num_typing
        @bs_num_typing = true
        @number = digit
      else
        candidate = @number * 10 + digit
        @number = candidate <= max_limit ? candidate : (candidate % (10 ** @digits_max))
      end
      @index = @digits_max - 1
      Sound.play_cursor
      refresh
      return
    end

    if BSControls.raw_repeat?(BSControls::SC_BACKSPACE)
      @bs_num_typing = true
      @number /= 10
      @index = @digits_max - 1
      Sound.play_cancel
      refresh
    elsif BSControls.raw_trigger?(BSControls::SC_DELETE)
      @bs_num_typing = true
      @number = 0
      @index = @digits_max - 1
      Sound.play_cancel
      refresh
    end
  end

  def bs_update_digit_mouse
    return unless BSControls.mouse_in_window? && !BSControls.help_visible?

    if @bs_num_wait_release
      @bs_num_wait_release = false unless BSControls.mouse_left_down?
    end

    # Клик по кнопке [OK] на верхней/нижней плашке подтверждает ввод одной мышью
    if BSControls.mouse_left_trigger? && !@bs_num_wait_release &&
       @bs_num_hint && @bs_num_hint.ok_hit?(BSControls.mouse_x, BSControls.mouse_y)
      BSControls.consume_mouse_left!
      process_ok
      return
    end

    if BSControls.mouse_moved? || BSControls.mouse_left_trigger? || BSControls.mouse_right_trigger?
      hit = bs_hit_digit_index
      if hit
        if BSControls.mouse_moved? && @index != hit
          @index = hit
          Sound.play_cursor
          update_cursor
        end
        if BSControls.mouse_left_trigger? && !@bs_num_wait_release
          BSControls.consume_mouse_left!
          @bs_num_typing = false
          if @index != hit
            @index = hit
            Sound.play_cursor
            update_cursor
          else
            place = 10 ** (@digits_max - 1 - @index)
            n = (@number / place) % 10
            @number = @number - n * place + ((n + 1) % 10) * place
            Sound.play_cursor
            refresh
          end
        elsif BSControls.mouse_right_trigger?
          BSControls.consume_mouse_right!
          @bs_num_typing = false
          @index = hit if @index != hit
          place = 10 ** (@digits_max - 1 - @index)
          n = (@number / place) % 10
          @number = @number - n * place + ((n + 9) % 10) * place
          Sound.play_cursor
          refresh
        end
      end
    end

    sv = BSControls.consume_scroll_v
    if sv != 0
      @bs_num_typing = false
      place = 10 ** (@digits_max - 1 - @index)
      n = (@number / place) % 10
      @number -= n * place
      n = sv > 0 ? ((n + 1) % 10) : ((n + 9) % 10)
      @number += n * place
      Sound.play_cursor
      refresh
    end
  end

  def bs_hit_digit_index
    mx = BSControls.mouse_x
    my = BSControls.mouse_y
    vx = viewport ? viewport.rect.x - viewport.ox : 0
    vy = viewport ? viewport.rect.y - viewport.oy : 0
    left = vx + x + padding
    top  = vy + y + padding
    return nil if mx < left || my < top
    return nil if mx >= vx + x + width - padding || my >= vy + y + height - padding_bottom
    cx = mx - left + ox
    cy = my - top + oy
    @digits_max.times do |i|
      r = item_rect(i)
      return i if cx >= r.x && cx < r.x + r.width && cy >= r.y && cy < r.y + r.height
    end
    nil
  end
end

# Ввод количества в магазине и окне синтеза (Window_ShopNumber и Window_ItemSynthesisNumber)
class Window_ShopNumber
  unless method_defined?(:bs_orig_shop_set)
    alias bs_orig_shop_set    set
    alias bs_orig_shop_update update
  end

  def bs_auto_mouse?
    false
  end

  def set(*args)
    @bs_shop_typing = false
    BSControls.mark_digit_capture!
    bs_orig_shop_set(*args)
  end

  def update
    if active && visible
      BSControls.mark_digit_capture!
      bs_update_shop_number_input if open?
    end
    bs_orig_shop_update
  end

  private

  def bs_update_shop_number_input
    return if BSControls.help_visible?

    if Input.repeat?(:LEFT) || Input.repeat?(:RIGHT) || Input.repeat?(:UP) || Input.repeat?(:DOWN)
      @bs_shop_typing = false
    end

    digit = BSControls.triggered_digit
    if digit
      last = @number
      if !@bs_shop_typing
        if digit == 0
          # Начальный '0' сбрасывает к 1 и не копит "15" при следующем нажатии '5'
          change_number(1 - @number)
          if @number != last
            Sound.play_cursor
            refresh
          end
          return
        end
        @bs_shop_typing = true
        candidate = digit
      else
        candidate = @number * 10 + digit
      end
      candidate = digit if candidate > @max && digit <= @max
      target = [[candidate, @max].min, 1].max
      change_number(target - @number)
      if @number != last
        Sound.play_cursor
        refresh
      end
      return
    end

    if BSControls.raw_repeat?(BSControls::SC_BACKSPACE)
      @bs_shop_typing = true
      last = @number
      target = [@number / 10, 1].max
      change_number(target - @number)
      if @number != last
        Sound.play_cancel
        refresh
      end
      return
    elsif BSControls.raw_trigger?(BSControls::SC_DELETE)
      @bs_shop_typing = false
      last = @number
      change_number(1 - @number)
      if @number != last
        Sound.play_cancel
        refresh
      end
      return
    end

    return unless BSControls.mouse_in_window?

    sv = BSControls.consume_scroll_v
    if sv != 0
      @bs_shop_typing = false
      step = BSControls.shift_down? ? 10 : 1
      last = @number
      change_number(sv > 0 ? step : -step)
      if @number != last
        Sound.play_cursor
        refresh
      end
    end

    if @bs_wait_mouse_release
      @bs_wait_mouse_release = false unless BSControls.mouse_left_down?
    end

    if BSControls.mouse_left_trigger? && !@bs_wait_mouse_release &&
       bs_point_inside_window?(BSControls.mouse_x, BSControls.mouse_y)
      BSControls.consume_mouse_left!
      BSControls.guard_button_until_release!(:B)
      process_ok if ok_enabled?
    elsif BSControls.mouse_right_trigger?
      BSControls.consume_mouse_right!
      BSControls.guard_button_until_release!(:B)
      process_cancel if cancel_enabled?
    end
  end
end

# Патчим подсказку клавиши в окне синтеза (вместо старой 'D:' теперь 'C:')
if defined?(Window_ItemSynthesisChange)
  class Window_ItemSynthesisChange
    unless method_defined?(:bs_orig_synth_change_refresh)
      alias bs_orig_synth_change_refresh refresh
    end

    def refresh
      contents.clear
      text = defined?(EasyCompose) ?
        'C: Смена показа Материалов ⇔ Статов' :
        'C: Price ⇔ Stats Display Swap'
      draw_text(0, 0, contents_width, line_height, text, 1)
    end
  end
end

# BS2 Склад предметов (Window_IKInput): O(1) прямой ввод цифр 0-9, +/-, Backspace, колёсико и клики
if defined?(Window_IKInput)
  class Window_IKInput
    unless method_defined?(:bs_orig_ik_update)
      alias bs_orig_ik_update update
      alias bs_orig_ik_show   show
    end

    def bs_auto_mouse?
      false
    end

    def show
      @bs_ik_typing = false
      @bs_ik_sign   = 1
      @bs_ik_wait_release = BSControls.mouse_left_down?
      BSControls.mark_digit_capture!
      bs_orig_ik_show
    end

    def update
      if visible
        BSControls.mark_digit_capture!
        return if bs_update_ik_controls
      end
      bs_orig_ik_update
    end

    private

    def bs_ik_max_deposit(item)
      have = $game_party.item_number(item)
      room = $game_party.max_item_keep_number(item) - $game_party.item_keep_number(item)
      [[have, room].min, 0].max
    end

    def bs_ik_max_withdraw(item)
      kept = $game_party.item_keep_number(item)
      room = $game_party.max_item_number(item) - $game_party.item_number(item)
      [[kept, room].min, 0].max
    end

    def bs_ik_set_signed_amount(item, target_signed, silent_cursor: false)
      return false unless item
      prev = @number
      if target_signed > 0
        lim = bs_ik_max_deposit(item)
        @number = [target_signed, lim].min
      elsif target_signed < 0
        lim = bs_ik_max_withdraw(item)
        @number = -[-target_signed, lim].min
      else
        @number = 0
      end
      return false if @number == prev
      # refresh_number в BS2 [202] сам играет Sound.play_cursor, если @last_number != @number
      @last_number = @number if silent_cursor
      refresh_number
      true
    end

    def bs_ik_close_cancel
      Sound.play_cancel
      BSControls.guard_button_until_release!(:B)
      hide
      deactivate
      @description_window.hide if defined?(ITEM_KEEPER) && ITEM_KEEPER::DESCRIPT && @description_window
      @item_window.activate if @item_window
    end

    def bs_update_ik_controls
      return true if BSControls.help_visible?

      item = @item_window ? @item_window.item : nil
      if @bs_ik_wait_release
        @bs_ik_wait_release = false unless BSControls.mouse_left_down?
      end
      if Input.press?(:UP) || Input.press?(:DOWN) || Input.press?(:LEFT) || Input.press?(:RIGHT)
        @bs_ik_typing = false
      end

      # Переключение знака: '+' — положить на склад, '-' — забрать со склада
      # (возвращаем true, чтобы Shift при наборе Shift+= не вызывал +100 в bs_orig_ik_update)
      if BSControls.raw_trigger?(BSControls::SC_MINUS) || BSControls.raw_trigger?(BSControls::SC_KP_MINUS)
        @bs_ik_sign = -1
        bs_ik_set_signed_amount(item, -@number.abs) if @number > 0 && item
        return true
      elsif BSControls.raw_trigger?(BSControls::SC_EQUALS) || BSControls.raw_trigger?(BSControls::SC_KP_PLUS)
        @bs_ik_sign = 1
        bs_ik_set_signed_amount(item, @number.abs) if @number < 0 && item
        return true
      end

      # Прямой ввод цифр 0-9 (верхний ряд и Numpad, за O(1))
      digit = BSControls.triggered_digit
      if digit && item
        sign = if @number > 0
                 1
               elsif @number < 0
                 -1
               elsif @bs_ik_sign == -1
                 -1
               else
                 $game_party.item_number(item) > 0 ? 1 : -1
               end
        @bs_ik_sign = sign
        lim = sign > 0 ? bs_ik_max_deposit(item) : bs_ik_max_withdraw(item)
        base = @bs_ik_typing ? @number.abs : 0
        @bs_ik_typing = true
        mag = base * 10 + digit
        mag = digit if mag > lim && digit <= lim
        bs_ik_set_signed_amount(item, sign * mag)
        return true
      end

      if BSControls.raw_repeat?(BSControls::SC_BACKSPACE) && item
        @bs_ik_typing = true
        sign = @number < 0 ? -1 : 1
        mag = @number.abs / 10
        Sound.play_cancel if bs_ik_set_signed_amount(item, sign * mag, silent_cursor: true)
        return true
      elsif BSControls.raw_trigger?(BSControls::SC_DELETE) && item
        @bs_ik_typing = false
        Sound.play_cancel if bs_ik_set_signed_amount(item, 0, silent_cursor: true)
        return true
      end

      return false unless BSControls.mouse_in_window?

      # Колёсико мыши: ±1 (Alt + колёсико: ±10; Shift оставлен под +100 оригинала)
      sv = BSControls.consume_scroll_v
      if sv != 0 && item
        @bs_ik_typing = false
        step = BSControls.alt_down? ? 10 : 1
        bs_ik_set_signed_amount(item, @number + (sv > 0 ? step : -step))
        return true
      end

      if BSControls.mouse_left_trigger? && !@bs_ik_wait_release &&
         bs_point_inside_window?(BSControls.mouse_x, BSControls.mouse_y)
        BSControls.consume_mouse_left!
        BSControls.guard_button_until_release!(:B)
        Sound.play_ok
        $game_party.item_keep(item, @number) if item
        hide
        deactivate
        @description_window.hide if defined?(ITEM_KEEPER) && ITEM_KEEPER::DESCRIPT && @description_window
        if defined?(ITEM_KEEPER) && ITEM_KEEPER::FLAG
          @item_window.draw_item(@item_window.index, true)
        else
          @item_window.refresh
        end
        @item_window.activate
        return true
      elsif BSControls.mouse_right_trigger?
        BSControls.consume_mouse_right!
        bs_ik_close_cancel
        return true
      end
      false
    end
  end
end

# ==============================================================================
# 4. Мышь во всех меню, списках, бою, выборах и статусах (Window_Selectable)
# ==============================================================================
class Window_Base
  def bs_point_inside_window?(mx, my)
    return false unless visible && open?
    vx = viewport ? viewport.rect.x - viewport.ox : 0
    vy = viewport ? viewport.rect.y - viewport.oy : 0
    if viewport
      vr = viewport.rect
      return false if mx < vr.x || my < vr.y || mx >= vr.x + vr.width || my >= vr.y + vr.height
    end
    wx = vx + x
    wy = vy + y
    mx >= wx && mx < wx + width && my >= wy && my < wy + height
  end
end

class Window_Selectable
  unless method_defined?(:bs_orig_sel_update)
    alias bs_orig_sel_update  update
    alias bs_orig_sel_active= active=
  end

  def bs_auto_mouse?
    true
  end

  def bs_mouse_item_max
    item_max
  end

  def active=(val)
    if val && !active
      @bs_activated_tick = BSControls.frame_tick
      @bs_wait_mouse_release = BSControls.mouse_left_down?
    end
    self.bs_orig_sel_active = val
  end

  # Точный хит-тест координат экрана с учётом viewport, padding, ox/oy и видимого диапазона строк
  def bs_hit_test_index(max_override = nil)
    count = max_override || bs_mouse_item_max
    return nil if count <= 0 || !visible || !open?

    mx = BSControls.mouse_x
    my = BSControls.mouse_y
    vx = viewport ? viewport.rect.x - viewport.ox : 0
    vy = viewport ? viewport.rect.y - viewport.oy : 0

    left   = vx + x + padding
    top    = vy + y + padding
    right  = vx + x + width - padding
    bottom = vy + y + height - padding_bottom

    if viewport
      vr = viewport.rect
      left   = vr.x if left < vr.x
      top    = vr.y if top < vr.y
      right  = vr.x + vr.width  if right > vr.x + vr.width
      bottom = vr.y + vr.height if bottom > vr.y + vr.height
    end

    return nil if mx < left || mx >= right || my < top || my >= bottom

    cx = mx - (vx + x + padding) + ox
    cy = my - (vy + y + padding) + oy

    # Ограничиваем цикл видимыми строками для больших списков (200-500 предметов в BS2)
    start_i = 0
    end_i   = count
    if max_override.nil? && col_max > 0 && page_row_max > 0 && count > page_item_max
      tr = top_row
      start_i = tr > 0 ? tr * col_max : 0
      lim_i   = (bottom_row + 2) * col_max
      end_i   = lim_i if lim_i < end_i
    end

    i = start_i
    while i < end_i
      r = item_rect(i)
      if r.width > 0 && r.height > 0 &&
         cx >= r.x && cx < r.x + r.width && cy >= r.y && cy < r.y + r.height
        return i
      end
      i += 1
    end
    nil
  end

  def update
    bs_orig_sel_update
    bs_update_mouse if bs_auto_mouse? && active && open? && visible
  end

  private

  def bs_update_mouse
    return if BSControls.text_capture_active? || BSControls.help_visible?
    return unless BSControls.mouse_in_window?

    if @bs_wait_mouse_release
      @bs_wait_mouse_release = false unless BSControls.mouse_left_down?
    end

    # Выбор всей партии/всех врагов (cursor_all): подтверждение кликом по окну
    if @cursor_all
      if BSControls.mouse_left_trigger? && !@bs_wait_mouse_release &&
         bs_point_inside_window?(BSControls.mouse_x, BSControls.mouse_y)
        BSControls.consume_mouse_left!
        process_ok if ok_enabled?
      end
      return
    end

    return unless cursor_movable?

    # Колёсико мыши: только если окно реально прокручиваемо/выбираемо (не съедаем scroll_v у Window_Status)
    sv = BSControls.scroll_v
    if sv != 0 && bs_point_inside_window?(BSControls.mouse_x, BSControls.mouse_y)
      BSControls.consume_scroll_v
      bs_handle_mouse_wheel(sv)
    end

    # Не делаем лишних аллокаций Rect при неподвижной мыши без клика
    return unless BSControls.mouse_moved? || BSControls.mouse_left_trigger?

    hit = bs_hit_test_index
    return unless hit

    # Наведение меняет курсор ТОЛЬКО при реальном движении мыши (не мешает WASD)
    if BSControls.mouse_moved? && @index != hit
      last_index = @index
      select(hit)
      Sound.play_cursor if @index != last_index
    end

    # Клик ЛКМ: выбирает пункт и подтверждает
    if BSControls.mouse_left_trigger? && !@bs_wait_mouse_release
      # Защита от случайного мисклика в окне выборов сразу после прокликивания текста
      if is_a?(Window_ChoiceList) && @bs_activated_tick &&
         (BSControls.frame_tick - @bs_activated_tick) < 10
        BSControls.consume_mouse_left!
        return
      end
      BSControls.consume_mouse_left!
      select(hit) if @index != hit
      process_ok if ok_enabled? && @index == hit
    end
  end

  def bs_handle_mouse_wheel(sv)
    return unless cursor_movable?
    last_index = @index
    if row_max > page_row_max
      if sv > 0
        self.top_row -= 1
        select([@index - col_max, 0].max) if @index >= 0 && row > bottom_row
      else
        self.top_row += 1
        select([@index + col_max, item_max - 1].min) if @index >= 0 && row < top_row
      end
    elsif horizontal?
      sv > 0 ? cursor_left(true) : cursor_right(true)
    else
      sv > 0 ? cursor_up(true) : cursor_down(true)
    end
    Sound.play_cursor if @index != last_index
  end
end

# Бой: наведение и клик прямо по спрайтам врагов (с учётом Z-порядка и прозрачности PNG)
class Window_BattleEnemy
  unless method_defined?(:bs_orig_enemy_update)
    alias bs_orig_enemy_update update
  end

  def update
    bs_orig_enemy_update
    bs_update_enemy_sprite_mouse if active && open? && visible
  end

  private

  def bs_update_enemy_sprite_mouse
    return if BSControls.help_visible? || !BSControls.mouse_in_window?
    return if @bs_wait_mouse_release
    return unless BSControls.mouse_moved? || BSControls.mouse_left_trigger?

    hit = bs_hit_enemy_sprite_index
    return unless hit
    if BSControls.mouse_moved? && @index != hit
      select(hit)
      Sound.play_cursor
    end
    if BSControls.mouse_left_trigger?
      BSControls.consume_mouse_left!
      select(hit) if @index != hit
      process_ok if ok_enabled?
    end
  end

  def bs_hit_enemy_sprite_index
    scene = defined?(SceneManager) ? SceneManager.scene : nil
    return nil unless scene && scene.is_a?(Scene_Battle)
    spriteset = scene.instance_variable_get(:@spriteset)
    return nil unless spriteset
    enemy_sprites = spriteset.instance_variable_get(:@enemy_sprites)
    return nil unless enemy_sprites

    mx = BSControls.mouse_x
    my = BSControls.mouse_y
    return nil if bs_point_inside_window?(mx, my)
    alive = $game_troop.alive_members
    return nil if alive.empty?

    best_opaque_idx = nil
    best_opaque_z   = -999_999
    best_box_idx    = nil
    best_box_z      = -999_999

    enemy_sprites.each do |sp|
      next unless sp && !sp.disposed? && sp.visible && sp.opacity > 0 &&
                  sp.bitmap && !sp.bitmap.disposed? && sp.battler
      idx = alive.index(sp.battler)
      next unless idx
      zx = sp.zoom_x
      zy = sp.zoom_y
      next if zx <= 0 || zy <= 0
      bw = sp.bitmap.width
      bh = sp.bitmap.height
      w = (bw * zx).to_i
      h = (bh * zy).to_i
      next if w <= 0 || h <= 0
      sx = sp.x - (sp.ox * zx).to_i
      sy = sp.y - (sp.oy * zy).to_i
      if sp.viewport
        sx += sp.viewport.rect.x - sp.viewport.ox
        sy += sp.viewport.rect.y - sp.viewport.oy
      end
      next unless mx >= sx && mx < sx + w && my >= sy && my < sy + h

      z = sp.z
      if z >= best_box_z
        best_box_z   = z
        best_box_idx = idx
      end

      px = ((mx - sx) / zx).to_i
      py = ((my - sy) / zy).to_i
      px = bw - 1 - px if sp.mirror
      if px >= 0 && px < bw && py >= 0 && py < bh && sp.bitmap.get_pixel(px, py).alpha > 16
        if z >= best_opaque_z
          best_opaque_z   = z
          best_opaque_idx = idx
        end
      end
    end

    best_opaque_idx.nil? ? best_box_idx : best_opaque_idx
  end
end

# BS2 подробный экран статуса (в BS2 [200] turn_page_up = следующая страница, turn_page_down = предыдущая)
class Window_Status
  unless method_defined?(:bs_orig_status_update)
    alias bs_orig_status_update update
  end

  def bs_auto_mouse?
    !respond_to?(:turn_page_up)
  end

  def update
    bs_orig_status_update
    return unless active && open? && visible && BSControls.mouse_in_window? && !BSControls.help_visible?
    if @bs_wait_mouse_release
      @bs_wait_mouse_release = false unless BSControls.mouse_left_down?
    end
    return unless respond_to?(:turn_page_up) && respond_to?(:turn_page_down)

    sv = BSControls.consume_scroll_v
    if sv < 0
      turn_page_up   # вперёд (в BS2 [200] @page += 1)
    elsif sv > 0
      turn_page_down # назад  (в BS2 [200] @page -= 1)
    elsif BSControls.mouse_left_trigger? && !@bs_wait_mouse_release &&
          bs_point_inside_window?(BSControls.mouse_x, BSControls.mouse_y)
      BSControls.consume_mouse_left!
      turn_page_up
    end
  end
end

# ==============================================================================
# 5. Экран сохранения/загрузки (Scene_File не использует Window_Selectable)
# ==============================================================================
class Scene_File
  unless method_defined?(:bs_orig_file_update_selection)
    alias bs_orig_file_update_selection update_savefile_selection
  end

  def update_savefile_selection
    return if bs_update_savefile_mouse
    bs_orig_file_update_selection
  end

  private

  def bs_update_savefile_mouse
    return false if BSControls.help_visible? || !BSControls.mouse_in_window?

    # Прокрутка слотов колёсиком сразу двигает viewport и держит курсор внутри окна
    sv = BSControls.consume_scroll_v
    if sv != 0
      last_top = top_index
      last_idx = @index
      self.top_index = sv > 0 ? (top_index - 1) : (top_index + 1)
      if @index < top_index
        @index = top_index
      elsif @index > bottom_index
        @index = bottom_index
      elsif top_index == last_top
        # Уже у края списка — сдвигаем курсор до первого/последнего слота
        sv > 0 ? cursor_up(false) : cursor_down(false)
      end
      if @index != last_idx
        @savefile_windows[last_idx].selected = false
        @savefile_windows[@index].selected = true
        Sound.play_cursor
      elsif top_index != last_top
        Sound.play_cursor
      end
      return false
    end

    return false unless BSControls.mouse_moved? || BSControls.mouse_left_trigger?

    vr = @savefile_viewport.rect
    mx = BSControls.mouse_x
    my = BSControls.mouse_y
    return false if mx < vr.x || mx >= vr.x + vr.width || my < vr.y || my >= vr.y + vr.height

    rel_y = my - vr.y + @savefile_viewport.oy
    h = savefile_height
    return false if h <= 0
    hit = rel_y / h
    return false if hit < 0 || hit >= item_max

    if BSControls.mouse_moved? && @index != hit
      @savefile_windows[@index].selected = false
      @index = hit
      @savefile_windows[@index].selected = true
      Sound.play_cursor
    end

    if BSControls.mouse_left_trigger?
      BSControls.consume_mouse_left!
      if @index != hit
        @savefile_windows[@index].selected = false
        @index = hit
        @savefile_windows[@index].selected = true
      end
      on_savefile_ok
      return true
    end
    false
  end
end

# ==============================================================================
# 6. Диалоги (Window_Message), скролл-текст и Game Over
# ==============================================================================
class Window_Message
  unless method_defined?(:bs_orig_update_show_fast)
    alias bs_orig_update_show_fast update_show_fast
  end

  def update_show_fast
    bs_orig_update_show_fast
    if BSControls.mouse_left_trigger? && BSControls.mouse_in_screen? && !BSControls.help_visible?
      @show_fast = true
      BSControls.consume_mouse_left!
    end
  end

  def input_pause
    return if defined?(M_SKIP) && M_SKIP.seal
    self.pause = true
    wait(defined?(M_SKIP) ? M_SKIP::WAIT : 10)
    loop do
      break if defined?(M_SKIP) && M_SKIP.seal
      break if Input.trigger?(:B) || Input.trigger?(:C)
      if BSControls.mouse_left_trigger? && BSControls.mouse_in_screen? && !BSControls.help_visible?
        BSControls.consume_mouse_left!
        break
      end
      Fiber.yield
    end
    Input.update
    self.pause = false
  end
end

class Window_ScrollText
  unless method_defined?(:bs_orig_show_fast?)
    alias bs_orig_show_fast? show_fast?
  end

  def show_fast?
    bs_orig_show_fast? || (BSControls.mouse_left_down? && BSControls.mouse_in_screen? && !BSControls.help_visible?)
  end
end

class Scene_Gameover
  unless method_defined?(:bs_orig_gameover_update)
    alias bs_orig_gameover_update update
  end

  def update
    bs_orig_gameover_update
    if !scene_changing? && BSControls.mouse_left_trigger? &&
       BSControls.mouse_in_screen? && !BSControls.help_visible?
      BSControls.consume_mouse_left!
      goto_title
    end
  end
end

# ==============================================================================
# 7. Карта: клик для ходьбы (A* с двоичной кучей, 8 направлений, KURE::RegionPass),
#    авто-взаимодействие с NPC/объектами, удержание ЛКМ + маркер цели
# ==============================================================================
class Game_Player
  attr_reader :bs_dest_x, :bs_dest_y

  unless private_method_defined?(:bs_orig_player_init) || method_defined?(:bs_orig_player_init)
    alias bs_orig_player_init             initialize
    alias bs_orig_player_moveto           moveto
    alias bs_orig_player_reserve_transfer reserve_transfer
    alias bs_orig_player_move_by_input    move_by_input
  end

  BS_PATH_MAX_NODES = 600
  BS_PATH_MAX_DIST  = 32
  BS_DIRS_4 = [
    [0, 1, 2, 10], [-1, 0, 4, 10], [1, 0, 6, 10], [0, -1, 8, 10]
  ].freeze
  BS_DIRS_8 = [
    [0, 1, 2, 10], [-1, 0, 4, 10], [1, 0, 6, 10], [0, -1, 8, 10],
    [-1, 1, 1, 14], [1, 1, 3, 14], [-1, -1, 7, 14], [1, -1, 9, 14]
  ].freeze

  def initialize
    bs_orig_player_init
    bs_clear_mouse_move
  end

  def moveto(x, y)
    bs_clear_mouse_move
    bs_orig_player_moveto(x, y)
  end

  def reserve_transfer(map_id, x, y, d = 2)
    bs_clear_mouse_move
    bs_orig_player_reserve_transfer(map_id, x, y, d)
  end

  def bs_clear_mouse_move
    @bs_path            = nil
    @bs_dest_x          = nil
    @bs_dest_y          = nil
    @bs_interact_target = nil
    @bs_repath_tried    = false
    @bs_last_drag_tile  = nil
    @bs_map_drag_armed  = false
  end

  def bs_mouse_destination_active?
    !@bs_dest_x.nil? &&
      !$game_message.busy? && !$game_message.visible &&
      !$game_map.interpreter.running? && !@move_route_forcing
  end

  def bs_start_mouse_move(tx, ty)
    return if defined?(MOVE_CONTROL) && MOVE_CONTROL::MOVE_SEAL_SWITCH > 0 &&
              $game_switches[MOVE_CONTROL::MOVE_SEAL_SWITCH]
    return if @move_route_forcing || @followers.gathering?
    return if $game_message.busy? || $game_message.visible || $game_map.interpreter.running?
    return unless $game_map.valid?(tx, ty)

    @bs_repath_tried = false

    # Клик прямо по себе — проверка события под ногами / транспорт
    if tx == @x && ty == @y
      bs_clear_mouse_move
      if movable?
        return if get_on_off_vehicle
        check_action_event
      end
      return
    end

    # Клик по соседней клетке (по прямой) с объектом/NPC/прилавком — мгновенно повернуться и поговорить!
    adj_dir = bs_cardinal_dir_between(@x, @y, tx, ty)
    if adj_dir > 0 && bs_tile_interactive?(tx, ty, adj_dir)
      bs_clear_mouse_move
      if movable?
        set_direction(adj_dir)
        return if get_on_off_vehicle
        check_action_event
      else
        @bs_path = []
        @bs_dest_x = tx
        @bs_dest_y = ty
        @bs_interact_target = [tx, ty]
      end
      return
    end

    path, interact = bs_compute_path(tx, ty)
    if path
      @bs_path            = path
      @bs_dest_x          = tx
      @bs_dest_y          = ty
      @bs_interact_target = interact
    else
      bs_clear_mouse_move
    end
  end

  def move_by_input
    # Если началось событие/катсцена/диалог — сбрасываем маршрут, чтобы не доигрывался потом
    if $game_map.interpreter.running? || @move_route_forcing ||
       $game_message.busy? || $game_message.visible
      bs_clear_mouse_move if @bs_path || @bs_interact_target || @bs_map_drag_armed
      bs_orig_player_move_by_input
      return
    end

    # Опрашиваем клики по карте сразу после Input.update и окон диалогов (0 кадров задержки)
    bs_poll_map_mouse if defined?(SceneManager) && SceneManager.scene.is_a?(Scene_Map)

    # Любое нажатие клавиатуры немедленно отменяет авто-ходьбу мышью
    if Input.dir8 != 0 || Input.trigger?(:B) || Input.trigger?(:C)
      bs_clear_mouse_move if @bs_path || @bs_interact_target
      bs_orig_player_move_by_input
      return
    end

    if @bs_path || @bs_interact_target
      bs_step_mouse_path
      return
    end

    bs_orig_player_move_by_input
  end

  private

  def bs_poll_map_mouse
    if !BSControls.mouse_left_down?
      @bs_map_drag_armed = false
    end
    return if BSControls.help_visible? || !BSControls.mouse_in_screen?

    if BSControls.mouse_left_trigger?
      BSControls.consume_mouse_left!
      @bs_map_drag_armed = true
      tx = $game_map.round_x(($game_map.display_x + BSControls.mouse_x / 32.0).floor)
      ty = $game_map.round_y(($game_map.display_y + BSControls.mouse_y / 32.0).floor)
      @bs_last_drag_tile = [tx, ty]
      bs_start_mouse_move(tx, ty)
    elsif @bs_map_drag_armed && BSControls.mouse_left_down? &&
          BSControls.mouse_left_hold_frames >= 12 &&
          (BSControls.mouse_left_hold_frames % 6) == 0
      tx = $game_map.round_x(($game_map.display_x + BSControls.mouse_x / 32.0).floor)
      ty = $game_map.round_y(($game_map.display_y + BSControls.mouse_y / 32.0).floor)
      if @bs_last_drag_tile != [tx, ty]
        @bs_last_drag_tile = [tx, ty]
        bs_start_mouse_move(tx, ty)
      end
    end
  end

  def bs_step_mouse_path
    if !movable? ||
       (defined?(MOVE_CONTROL) && MOVE_CONTROL::MOVE_SEAL_SWITCH > 0 &&
        $game_switches[MOVE_CONTROL::MOVE_SEAL_SWITCH])
      return
    end

    if @bs_path && !@bs_path.empty?
      dir = @bs_path.shift
      bs_perform_step(dir)
      # Если касанием запустилось событие (дверь/NPC) или переход — не перестраиваемся в обход!
      if $game_map.any_event_starting? || $game_map.interpreter.running? || transfer?
        bs_clear_mouse_move
        return
      end
      unless @move_succeed
        # Если путь перекрыл движущийся NPC — 1 раз перестраиваем маршрут
        if !@bs_repath_tried && @bs_dest_x && @bs_dest_y
          @bs_repath_tried = true
          new_path, new_int = bs_compute_path(@bs_dest_x, @bs_dest_y)
          if new_path && !new_path.empty?
            @bs_path = new_path
            @bs_interact_target = new_int
            bs_perform_step(@bs_path.shift)
            if $game_map.any_event_starting? || $game_map.interpreter.running? || transfer?
              bs_clear_mouse_move
            end
          elsif new_path && new_int
            @bs_path = []
            @bs_interact_target = new_int
            bs_finish_interact
          else
            bs_clear_mouse_move
          end
        else
          bs_clear_mouse_move
        end
      end
      return
    end

    bs_finish_interact
  end

  def bs_finish_interact
    target = @bs_interact_target
    bs_clear_mouse_move
    return unless target
    if target[0] == @x && target[1] == @y
      return if get_on_off_vehicle
      check_action_event
    else
      d = bs_cardinal_dir_between(@x, @y, target[0], target[1])
      if d > 0
        set_direction(d)
        return if get_on_off_vehicle
        check_action_event
      end
    end
  end

  def bs_perform_step(dir)
    case dir
    when 2, 4, 6, 8
      move_straight(dir)
    when 1
      move_diagonal(4, 2)
    when 3
      move_diagonal(6, 2)
    when 7
      move_diagonal(4, 8)
    when 9
      move_diagonal(6, 8)
    end
  end

  def bs_four_dir_only?
    defined?(MOVE_CONTROL) && MOVE_CONTROL::FOUR_MOVE_SWITCH > 0 &&
      $game_switches[MOVE_CONTROL::FOUR_MOVE_SWITCH]
  end

  # В RGSS3 (VX Ace) нет Game_Map#delta_x/delta_y — реализуем с учётом зацикленных карт
  def bs_delta_x(x1, x2)
    d = x1 - x2
    if $game_map.loop_horizontal?
      w = $game_map.width
      if d.abs > w / 2
        d = d < 0 ? d + w : d - w
      end
    end
    d
  end

  def bs_delta_y(y1, y2)
    d = y1 - y2
    if $game_map.loop_vertical?
      h = $game_map.height
      if d.abs > h / 2
        d = d < 0 ? d + h : d - h
      end
    end
    d
  end

  def bs_cardinal_dir_between(x1, y1, x2, y2)
    dx = bs_delta_x(x2, x1)
    dy = bs_delta_y(y2, y1)
    if dx == 0 && dy == 1
      2
    elsif dx == 0 && dy == -1
      8
    elsif dx == -1 && dy == 0
      4
    elsif dx == 1 && dy == 0
      6
    elsif dx == 0 && dy == 2 && $game_map.counter?($game_map.round_x(x1), $game_map.round_y(y1 + 1))
      2
    elsif dx == 0 && dy == -2 && $game_map.counter?($game_map.round_x(x1), $game_map.round_y(y1 - 1))
      8
    elsif dx == -2 && dy == 0 && $game_map.counter?($game_map.round_x(x1 - 1), $game_map.round_y(y1))
      4
    elsif dx == 2 && dy == 0 && $game_map.counter?($game_map.round_x(x1 + 1), $game_map.round_y(y1))
      6
    else
      0
    end
  end

  def bs_event_has_commands?(ev)
    ev.list && ev.list.size > 1
  end

  def bs_event_same_layer?(ev)
    !ev.respond_to?(:same_height?) || ev.same_height?
  end

  def bs_tile_interactive?(tx, ty, approach_dir = 0)
    $game_map.events_xy(tx, ty).each do |ev|
      next unless ev.normal_priority? && !ev.through && ev.trigger_in?([0, 1, 2])
      next unless bs_event_has_commands?(ev) && bs_event_same_layer?(ev)
      return true
    end
    return true if $game_map.boat && $game_map.boat.pos?(tx, ty)
    return true if $game_map.ship && $game_map.ship.pos?(tx, ty)
    if approach_dir > 0 && $game_map.counter?(tx, ty)
      x3 = $game_map.round_x_with_direction(tx, approach_dir)
      y3 = $game_map.round_y_with_direction(ty, approach_dir)
      $game_map.events_xy(x3, y3).each do |ev|
        next unless ev.normal_priority? && !ev.through && ev.trigger_in?([0, 1, 2])
        next unless bs_event_has_commands?(ev) && bs_event_same_layer?(ev)
        return true
      end
    end
    false
  end

  def bs_tile_here_action?(tx, ty)
    $game_map.events_xy(tx, ty).any? do |ev|
      !ev.normal_priority? && ev.trigger_in?([0]) &&
        bs_event_has_commands?(ev) && bs_event_same_layer?(ev)
    end
  end

  # Двоичная мин-куча [f, key] для A* (O(log N) вместо O(N) delete_at)
  def bs_heap_push(heap, f, key)
    heap.push([f, key])
    i = heap.size - 1
    while i > 0
      p = (i - 1) >> 1
      break if heap[p][0] <= heap[i][0]
      heap[p], heap[i] = heap[i], heap[p]
      i = p
    end
  end

  def bs_heap_pop(heap)
    top = heap[0]
    last = heap.pop
    unless heap.empty?
      heap[0] = last
      n = heap.size
      i = 0
      loop do
        l = (i << 1) + 1
        break if l >= n
        r = l + 1
        s = (r < n && heap[r][0] < heap[l][0]) ? r : l
        break if heap[i][0] <= heap[s][0]
        heap[i], heap[s] = heap[s], heap[i]
        i = s
      end
    end
    top
  end

  # Быстрый ограниченный A* с сохранением @keep_region (KURE::RegionPass для мостов BS1/BS2)
  def bs_compute_path(tx, ty)
    sx = @x
    sy = @y
    return [nil, nil] if sx == tx && sy == ty

    has_keep_region = instance_variable_defined?(:@keep_region)
    saved_keep_region = has_keep_region ? @keep_region : nil

    begin
      tile_interactive = bs_tile_interactive?(tx, ty)
      approach_adjacent = tile_interactive || !bs_any_entry_passable?(tx, ty)
      dirs = bs_four_dir_only? ? BS_DIRS_4 : BS_DIRS_8

      # Соседние клетки для подхода к непроходимому тайлу / NPC / прилавку
      adj_goals = {}
      if approach_adjacent
        [[0, 1], [-1, 0], [1, 0], [0, -1]].each do |dx, dy|
          ax = $game_map.round_x(tx + dx)
          ay = $game_map.round_y(ty + dy)
          next unless $game_map.valid?(ax, ay)
          adj_goals[(ay << 12) | ax] = true
          if tile_interactive && $game_map.counter?(ax, ay)
            cx = $game_map.round_x(ax + dx)
            cy = $game_map.round_y(ay + dy)
            adj_goals[(cy << 12) | cx] = true if $game_map.valid?(cx, cy)
          end
        end
      end

      start_key = (sy << 12) | sx
      goal_key  = (ty << 12) | tx

      if approach_adjacent && adj_goals[start_key]
        return [[], tile_interactive ? [tx, ty] : nil]
      end

      start_h = bs_heuristic(sx, sy, tx, ty)
      g_cost  = { start_key => 0 }
      h_cache = { start_key => start_h }
      node_kr = has_keep_region ? { start_key => saved_keep_region } : nil
      parent  = {}
      p_dir   = {}
      closed  = {}
      heap    = [[start_h, start_key]]

      best_key  = start_key
      best_dist = start_h
      found_key = nil
      expanded  = 0

      while !heap.empty? && expanded < BS_PATH_MAX_NODES
        cur  = bs_heap_pop(heap)
        ckey = cur[1]
        next if closed[ckey]
        closed[ckey] = true
        expanded += 1

        cx = ckey & 0xFFF
        cy = ckey >> 12

        if ckey == goal_key || (approach_adjacent && adj_goals[ckey])
          found_key = ckey
          break
        end

        h_cur = h_cache[ckey]
        if h_cur < best_dist
          best_dist = h_cur
          best_key  = ckey
        end

        cg = g_cost[ckey]
        next if cg >= BS_PATH_MAX_DIST * 10
        cur_kr = has_keep_region ? node_kr[ckey] : nil

        dirs.each do |dx, dy, dcode, step_cost|
          nx = $game_map.round_x(cx + dx)
          ny = $game_map.round_y(cy + dy)
          next unless $game_map.valid?(nx, ny)
          nkey = (ny << 12) | nx
          next if closed[nkey]

          @keep_region = cur_kr if has_keep_region
          can_move = if dx == 0 || dy == 0
                       passable?(cx, cy, dcode)
                     else
                       horz = dx < 0 ? 4 : 6
                       vert = dy < 0 ? 8 : 2
                       diagonal_passable?(cx, cy, horz, vert)
                     end
          next_kr = has_keep_region ? @keep_region : nil
          next unless can_move

          ng = cg + step_cost
          prev_g = g_cost[nkey]
          if prev_g.nil? || ng < prev_g
            g_cost[nkey]  = ng
            parent[nkey]  = ckey
            p_dir[nkey]   = dcode
            node_kr[nkey] = next_kr if has_keep_region
            nh = (h_cache[nkey] ||= bs_heuristic(nx, ny, tx, ty))
            bs_heap_push(heap, ng + nh, nkey)
          end
        end
      end

      end_key = found_key || best_key
      return [nil, nil] if end_key == start_key

      path = []
      k = end_key
      while k != start_key
        path.push(p_dir[k])
        k = parent[k]
      end
      path.reverse!

      interact = if tile_interactive && adj_goals[end_key]
                   [tx, ty]
                 elsif end_key == goal_key && bs_tile_here_action?(tx, ty)
                   [tx, ty]
                 end
      [path, interact]
    ensure
      @keep_region = saved_keep_region if has_keep_region
    end
  end

  def bs_any_entry_passable?(tx, ty)
    has_kr = instance_variable_defined?(:@keep_region)
    saved_kr = has_kr ? @keep_region : nil
    begin
      [[0, 1, 8], [-1, 0, 6], [1, 0, 4], [0, -1, 2]].any? do |dx, dy, d|
        nx = $game_map.round_x(tx + dx)
        ny = $game_map.round_y(ty + dy)
        @keep_region = saved_kr if has_kr
        $game_map.valid?(nx, ny) && passable?(nx, ny, d)
      end
    ensure
      @keep_region = saved_kr if has_kr
    end
  end

  def bs_heuristic(x1, y1, x2, y2)
    dx = bs_delta_x(x2, x1).abs
    dy = bs_delta_y(y2, y1).abs
    if dx > dy
      dy * 14 + (dx - dy) * 10
    else
      dx * 14 + (dy - dx) * 10
    end
  end
end

class Scene_Map
  unless method_defined?(:bs_orig_map_terminate)
    alias bs_orig_map_terminate terminate
  end

  def terminate
    $game_player.bs_clear_mouse_move if $game_player
    bs_orig_map_terminate
  end
end

# Визуальный маркер целевой клетки на карте (как в RPG Maker MV/MZ)
class Spriteset_Map
  unless private_method_defined?(:bs_orig_smap_init) || method_defined?(:bs_orig_smap_init)
    alias bs_orig_smap_init    initialize
    alias bs_orig_smap_update  update
    alias bs_orig_smap_dispose dispose
  end

  def initialize
    bs_orig_smap_init
    bs_create_dest_sprite
  end

  def update
    bs_orig_smap_update
    bs_update_dest_sprite
  end

  def dispose
    bs_dispose_dest_sprite
    bs_orig_smap_dispose
  end

  private

  def bs_create_dest_sprite
    bmp = Bitmap.new(32, 32)
    outer = Color.new(255, 240, 190, 200)
    fill  = Color.new(255, 240, 190, 55)
    bmp.fill_rect(3, 3, 26, 26, fill)
    bmp.fill_rect(2, 2, 28, 2, outer)
    bmp.fill_rect(2, 28, 28, 2, outer)
    bmp.fill_rect(2, 2, 2, 28, outer)
    bmp.fill_rect(28, 2, 2, 28, outer)

    @bs_dest_sprite = Sprite.new(@viewport1)
    @bs_dest_sprite.bitmap = bmp
    @bs_dest_sprite.ox = 16
    @bs_dest_sprite.oy = 16
    @bs_dest_sprite.z = 9
    @bs_dest_sprite.visible = false
    @bs_dest_phase = 0
  end

  def bs_update_dest_sprite
    return unless @bs_dest_sprite && !@bs_dest_sprite.disposed?
    if $game_player && $game_player.bs_mouse_destination_active?
      @bs_dest_sprite.visible = true
      @bs_dest_sprite.x = ($game_map.adjust_x($game_player.bs_dest_x) * 32 + 16).round
      @bs_dest_sprite.y = ($game_map.adjust_y($game_player.bs_dest_y) * 32 + 16).round
      @bs_dest_phase = (@bs_dest_phase + 1) % 40
      pulse = Math.sin(@bs_dest_phase * Math::PI / 20.0)
      scale = 0.88 + pulse * 0.10
      @bs_dest_sprite.zoom_x = scale
      @bs_dest_sprite.zoom_y = scale
      @bs_dest_sprite.opacity = (165 + pulse * 55).to_i
    else
      @bs_dest_sprite.visible = false
    end
  end

  def bs_dispose_dest_sprite
    return unless @bs_dest_sprite && !@bs_dest_sprite.disposed?
    @bs_dest_sprite.bitmap.dispose if @bs_dest_sprite.bitmap && !@bs_dest_sprite.bitmap.disposed?
    @bs_dest_sprite.dispose
    @bs_dest_sprite = nil
  end
end
