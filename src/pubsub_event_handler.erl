-module(pubsub_event_handler).
-behaviour(gen_event).

-export([
         init/1,
         handle_event/2,
         handle_call/2,
         handle_info/2,
         terminate/2,
         code_change/3
        ]).

init([]) ->
    {ok, []}.

handle_event({published, Topic, Message, Count}, State) ->
    io:format(
      "[Event] Topic=~p Message=~p Subscribers=~p~n", [Topic, Message, Count]
     ),

    {ok, State}.

handle_call(_, State) ->
    {ok, ok, State}.

handle_info(_, State) ->
    {ok, State}.

terminate(_, _) ->
    ok.

code_change(_, State, _) ->
    {ok, State}.
