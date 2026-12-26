"""The fairy's mind. Run: python3 agent/fairy.py   (add --llm qwen3:4b for a local model)"""
import argparse
import json
import socket
import urllib.request

TOOLS = {
    "follow": "Fly beside the player.",
    "stay": "Wait at the current spot.",
    "gather_wood": "Fly to nearby trees and collect wood.",
    "build_wall": "Build a small wall in front of the player. Costs 6 wood.",
    "talk": "Only reply, without changing what you are doing.",
}
KEYWORDS = {"wall": "build_wall", "build": "build_wall", "wood": "gather_wood",
            "gather": "gather_wood", "stay": "stay", "wait": "stay",
            "follow": "follow", "come": "follow"}
LINES = {"follow": "Coming!", "stay": "I'll wait here.", "gather_wood": "Off to find wood.",
         "build_wall": "Building!", "talk": "Try: follow, stay, wood or wall."}


def rules(state):
    words = state["text"].lower()
    tool = next((t for k, t in KEYWORDS.items() if k in words), "talk")
    return tool, LINES[tool]


def llm(state, model):
    tools = [{"type": "function", "function": {
        "name": name, "description": text,
        "parameters": {"type": "object", "required": ["say"], "properties": {
            "say": {"type": "string", "description": "A short reply, under 12 words"}}}}}
        for name, text in TOOLS.items()]
    body = {"model": model, "stream": False, "think": False, "tools": tools, "messages": [
        {"role": "system", "content": "You are a cheerful fairy partner in a voxel game. "
                                      "Call exactly one tool."},
        {"role": "user", "content": json.dumps(state)}]}
    request = urllib.request.Request("http://localhost:11434/api/chat",
                                     json.dumps(body).encode(),
                                     {"Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=60) as response:
        call = json.load(response)["message"]["tool_calls"][0]["function"]
    if call["name"] not in TOOLS:
        raise ValueError("unknown tool " + call["name"])
    return call["name"], str(call["arguments"].get("say", LINES[call["name"]]))[:80]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--llm", metavar="MODEL")
    model = parser.parse_args().llm
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind(("127.0.0.1", 9999))
    print("Fairy brain ready.")
    while True:
        packet, address = sock.recvfrom(4096)
        state = json.loads(packet)
        try:
            tool, say = llm(state, model) if model else rules(state)
        except Exception as error:  # model missing, slow or confused
            print("Model failed, using rules:", error)
            tool, say = rules(state)
        print(repr(state["text"]), "->", tool)
        sock.sendto(json.dumps({"tool": tool, "say": say}).encode(), address)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        pass
