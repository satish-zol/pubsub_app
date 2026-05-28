{
 application,
 pubsub_app,

 [
  {description, "TCP based pubsub system"},
  {vsn, "1.0.0"},
  {modules, [
             pubsub_app,
             pubsub_sup,
             pubsub_shard,
             shard_router,
             tcp_server,
             tcp_client_handler,
             pubsub_event_handler
            ]
  },
  {registered, []},
  {applications,
   [
    kernel,
    stdlib
   ]
  },
  {
   mod,
   {
    pubsub_app,
    []
   }
  }
 ]
}.
