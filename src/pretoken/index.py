# pre token generation v2 trigger
# scopes are per-app-client in cognito, so per-user rbac has to happen here:
# we strip the python scope from anyone who isn't in the admin group.
# everyone keeps node. api gateway does the actual enforcement off the scope claim.

RESOURCE_SERVER = "termina-api"
PYTHON_SCOPE = f"{RESOURCE_SERVER}/python.invoke"


def lambda_handler(event, context):
    groups = (
        event.get("request", {})
        .get("groupConfiguration", {})
        .get("groupsToOverride")
        or []
    )

    # admins keep whatever scopes they asked for; non-admins lose python
    suppress = [] if "admin" in groups else [PYTHON_SCOPE]

    event["response"] = {
        "claimsAndScopeOverrideDetails": {
            "accessTokenGeneration": {
                "scopesToSuppress": suppress
            }
        }
    }
    return event
