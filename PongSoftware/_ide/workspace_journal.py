# 2026-12-08T12:38:32.908917251
import vitis

client = vitis.create_client()
client.set_workspace(path="PongSoftware")

platform = client.get_component(name="PongPlatform")
status = platform.build()

status = platform.build()

comp = client.get_component(name="PongApplicationWorking")
comp.build()

status = platform.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

status = platform.build()

comp.build()

