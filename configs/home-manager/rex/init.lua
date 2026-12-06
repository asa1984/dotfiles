-- Rex の設定。tmux と Herdr のキーバインドから移行した。
-- tmux と Herdr が重複するキーは Herdr の行を採用している(変換結果は同じ)。

-- セッション
rex.bind("alt+t", "session.switch")
rex.bind("alt+s", "session.switch")
rex.bind("alt+w", "session.switch")
rex.bind("alt+shift+n", "session.new")

-- タブ
rex.bind("alt+n", "client.tab.new")
rex.bind("alt+,", "client.tab.previous")
rex.bind("alt+.", "client.tab.next")
rex.bind("alt+r", "client.tab.rename")
rex.bind("alt+i", "client.tab.close")

-- ペインの分割
rex.bind("alt+/", "pane.split", { direction = "right" })
rex.bind("alt+-", "pane.split", { direction = "down" })

-- ペインのリサイズ
rex.bind("alt+shift+h", "pane.resize", { amount = 10, direction = "left" })
rex.bind("alt+shift+j", "pane.resize", { amount = 10, direction = "down" })
rex.bind("alt+shift+k", "pane.resize", { amount = 10, direction = "up" })
rex.bind("alt+shift+l", "pane.resize", { amount = 10, direction = "right" })
