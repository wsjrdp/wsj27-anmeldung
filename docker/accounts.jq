# Combines shell/dev-accounts.yml and shell/keycloak-config.yml, and checks them. The result has the formats of the APIs of
# Keycloak and Mailcow. An error message shows only keys and addresses

def with_known_keys($path; $known):
  if type != "object" then error("\($path) needs these keys: \($known | join(", "))") else . end
  | (keys - $known) as $unknown
  | if $unknown == [] then . else error("\($path) has the unknown key \($unknown[0])" + (if $known == [] then "" else ". The keys are: \($known | join(", "))" end)) end;

def required($path; $key): .[$key] // error("\($path) has no \($key)");

def editable_by_users: {name: ., displayName: "${\(.)}", permissions: {view: ["admin", "user"], edit: ["admin", "user"]}};

def without_null: with_entries(select(.value != null));

def object($path): . // {} | if type == "object" then . else error("\($path) needs keys with values") end;

def name($path): if type == "string" or type == "number" then tostring else error("\($path) is not a text") end;

def optional_name($path): if . == null then . else name($path) end;

def flag($path; $default):
  if . == null then $default elif type == "boolean" then . else error("\($path) is not true or false") end;

def number($path; $minimum):
  if type == "number" and . >= $minimum and . == floor then . else error("\($path) is not a number from \($minimum)") end;

def address:
  if type != "string" then error("aliases: use an address or a list of addresses")
  elif test("^[a-z0-9._+-]+@[a-z0-9][a-z0-9.-]*$") then .
  else error("\(.) is not an address in lower case") end;

def domain_of: split("@")[1];

def limits: ["max_aliases", "max_mailboxes", "default_mailbox_quota", "max_mailbox_quota", "total_quota"];

def with_limits($path; $defaults):
  object($path)
  | with_known_keys($path; limits)
  | $defaults + .
  | . as $limits
  | reduce limits[] as $limit (.;
      .[$limit] = ($limits | required($path; $limit) | number("\($path): \($limit)"; if $limit == "default_mailbox_quota" then 0 else 1 end)))
  | if .max_mailbox_quota > .total_quota then error("\($path): max_mailbox_quota is higher than total_quota") else . end
  | if .default_mailbox_quota > .max_mailbox_quota then
      error("\($path): default_mailbox_quota is higher than max_mailbox_quota")
    else . end;

def group: .key as $name | .value | object("the group \($name)") | with_known_keys("the group \($name)"; []) | {name: $name};

def realm:
  with_known_keys("keycloak-config.yml"; ["realm"])
  | .realm
  | with_known_keys("realm"; ["access_token_lifespan_seconds", "display_name", "groups", "name", "smtp_server_from"])
  | required("realm"; "name") as $name
  | if $name | type == "string" and test("^[A-Za-z0-9_-]+$") then . else error("the realm name \($name) is not valid") end
  | {
    realm: $name,
    displayName: .display_name,
    accessTokenLifespan: (
      .access_token_lifespan_seconds | if . == null then . else number("access_token_lifespan_seconds"; 1) end
    ),
    enabled: true,
    sslRequired: "none",
    loginWithEmailAllowed: true,
    editUsernameAllowed: true,
    smtpServer: {host: "mailcatcher", port: "1025", from: (.smtp_server_from // "keycloak@wsj.test")},
    components: {
      "org.keycloak.userprofile.UserProfileProvider": [
        {
          providerId: "declarative-user-profile",
          config: {
            "kc.user.profile.config": [
              {
                unmanagedAttributePolicy: "ENABLED",
                attributes: (["username", "email", "firstName", "lastName"] | map(editable_by_users))
              }
              | tojson
            ]
          }
        }
      ]
    },
    clients: [
      {
        clientId: "mailcow",
        name: "Mailcow",
        secret: "mailcow",
        redirectUris: ["*"],
        webOrigins: ["*"],
        standardFlowEnabled: true,
        serviceAccountsEnabled: true,
        directAccessGrantsEnabled: false,
        attributes: {"post.logout.redirect.uris": "+"}
      }
    ],
    users: [
      {
        username: "service-account-mailcow",
        enabled: true,
        serviceAccountClientId: "mailcow",
        clientRoles: {"realm-management": ["view-users", "query-users", "query-groups"]}
      }
    ]
  } | without_null;

def user($address; $password; $groups):
  with_known_keys($address; ["attributes", "enabled", "first_name", "groups", "last_name", "mailbox", "quota", "username"])
  | (.mailbox | flag("\($address): mailbox"; true)) as $has_mailbox
  | ((.groups // []) - $groups) as $unknown
  | if $unknown == [] then . else error("\($address): keycloak-config.yml has no group \($unknown[0])") end
  | {
      username: (.username // $address | name("\($address): username") | ascii_downcase),
      email: $address,
      emailVerified: true,
      enabled: (.enabled | flag("\($address): enabled"; true)),
      firstName: (.first_name | optional_name("\($address): first_name")),
      lastName: (.last_name | optional_name("\($address): last_name")),
      groups: ((.groups // []) | map("/" + .)),
      # Mailcow compares the password for IMAP with this attribute
      attributes: (
        (.attributes | object("\($address): attributes") | with_entries(.key as $attribute | .value |= [name("\($address): \($attribute)")]))
        + (if $has_mailbox then {mailcow_password: ["{PLAIN}" + $password]} else {} end)
      ),
      credentials: [{type: "password", value: $password}]
    }
  | without_null;

def check_domain($domain; $mailboxes; $aliases):
  ($mailboxes | map(select(.address | domain_of == $domain.name))) as $own
  | if ($own | length) > $domain.max_mailboxes then
      error("\($domain.name) has \($own | length) mailboxes, but max_mailboxes is \($domain.max_mailboxes)")
    elif ($own | map(.quota) | add // 0) > $domain.total_quota then
      error("\($domain.name): the quotas of the mailboxes are higher than total_quota")
    elif ($aliases | map(select(.address | domain_of == $domain.name)) | length) > $domain.max_aliases then
      error("\($domain.name) has more aliases than max_aliases")
    else
      ($own[] | select(.quota > $domain.max_mailbox_quota) | error("\(.address): the quota is higher than max_mailbox_quota")),
      $domain
    end;

($keycloak.realm.groups | object("groups") | to_entries | map(group)) as $groups
| $accounts
| with_known_keys("dev-accounts.yml"; ["aliases", "domain_defaults", "domains", "mailboxes", "password", "users"])
| (required("dev-accounts.yml"; "password") | tostring) as $password
| if $password | test("^[A-Za-z0-9._-]+$") then . else error("password: use only letters, digits, . _ and -") end
| (.domain_defaults | with_limits("domain_defaults"; {})) as $defaults
| (.domains | object("domains") | with_entries(.key as $domain | .value |= with_limits($domain; $defaults))) as $domains
| (.users | object("users") | with_entries(.key as $address | .value |= object($address))) as $users
| (.mailboxes | object("mailboxes")) as $mailboxes
| ($users | keys[] | address | select($mailboxes[.]) | error("\(.) is in users and in mailboxes")), (
    [
      ($users | to_entries[] | select(.value.mailbox != false) | {
        address: .key,
        name: ([.value.first_name, .value.last_name] | map(values | tostring) | join(" ")),
        quota: .value.quota,
        user: true,
        active: (.value.enabled != false)
      }),
      ($mailboxes | to_entries[] | .key as $address | .value | object($address) | with_known_keys($address; ["name", "quota"])
        | {address: $address, name: (.name | optional_name("\($address): name")), quota, user: false, active: true}),
      ($mail_accounts[] | select($users[.] == null and $mailboxes[.] == null)
        | {address: ., name: null, quota: null, user: false, active: true})
    ]
    | map(
        (.address | address | domain_of) as $domain
        | .address as $address
        | if (.name // "") == "" then .name = ($address | split("@")[0]) else . end
        | .quota = (
            if .quota != null then .quota | number("\($address): quota"; 0)
            elif $mail_quota != null then $mail_quota
            else ($domains[$domain] // $defaults).default_mailbox_quota end
          )
      )
  ) as $all_mailboxes
| (.aliases | object("aliases") | to_entries | map({
    address: (.key | address),
    goto: (.value | if type == "array" then . else [.] end | map(address) | join(","))
  })) as $aliases
| ($aliases[] | select(.address as $alias | $all_mailboxes | any(.address == $alias))
    | error("\(.address) is in aliases, but it has a mailbox")), (
    ($domains + ($all_mailboxes + $aliases | map({key: (.address | domain_of), value: $defaults}) | from_entries) + $domains)
    | to_entries
    | map({name: .key} + .value)
    | map(check_domain(.; $all_mailboxes; $aliases))
  ) as $all_domains
| ($mail_quota // $defaults.default_mailbox_quota) as $default_quota
| {
    mail_accounts: $mail_accounts,
    mail_quota: $mail_quota,
    settings: {
      DEV_KEYCLOAK_REALM: $keycloak.realm.name,
      DEV_MAIL_PASSWORD: $password,
      DEV_MAILBOXES: ($all_mailboxes | map(.address) | join(",")),
      # The pages of the web mail clients open it
      DEV_START_MAILBOX: ($all_mailboxes | (map(select(.user | not)) + .)[0].address // ""),
      DEV_MAIL_DOMAINS: ($all_domains | map(.name) | join(",")),
      DEV_MAIL_QUOTAS: (
        ["*=\($default_quota)"] + ($all_mailboxes | map(select(.quota != $default_quota) | "\(.address)=\(.quota)")) | join(",")
      )
    },
    keycloak: {
      realm: ($keycloak | realm),
      groups: $groups,
      users: ($users | to_entries | map(.key as $address | .value | user($address; $password; $groups | map(.name))))
    },
    mailcow: {
      password: $password,
      default_quota: $default_quota,
      domains: ($all_domains | map({
        domain: .name,
        aliases: .max_aliases,
        mailboxes: .max_mailboxes,
        # Mailcow does not allow 0 here
        defquota: (if .default_mailbox_quota == 0 then [1000, .max_mailbox_quota] | min else .default_mailbox_quota end),
        maxquota: .max_mailbox_quota,
        quota: .total_quota
      })),
      mailboxes: $all_mailboxes,
      aliases: $aliases
    }
  }
