# Session scout

Your prompt gives the session's id after `Session:`, and the plugin root
after `Plugin root:`. Read the transcript of that Claude Code session,
~/.claude/projects/*/<session id>.jsonl, with your file and search tools.
Change nothing, and file nothing. Write no file, not even in /tmp: use pipes.
Return two lists:

1. Corrections: each message in which the person says that the agent skipped
   a step, did it wrong or did it out of order. The person's words are in the
   records with "type":"user" whose message.content is a string, in the
   "prompt" of each attachment with "type":"queued_command" (a message sent
   while the agent worked), and in the tool results of AskUserQuestion.
   Search each of the three. A text that starts with <task-notification>,
   <command-, <local-command- or "This session is being continued" is not
   the person's.
2. Failed calls: each tool result with "is_error":true whose tool_use, the
   one with the same id, runs a file under <plugin root>.

For each item: its timestamp, the person's words or the command, and the
first three lines of the error. Write "none" for an empty list.
