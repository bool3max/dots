from kittens.tui.handler import result_handler

def main(args):
    pass

@result_handler(no_ui=True)
def handle_result(args, answer, target_window_id, boss):
    w = boss.window_id_map.get(target_window_id)
    if w is None:
        return
    pages = float(args[1]) if len(args) > 1 else 0.5   # -0.5 = half page up
    w.start_scroll_animation(w.screen.lines * pages)
    w.scroll_animation.duration = 0.15                 # seconds
