CREATE DATABASE IF NOT EXISTS nutrition_platform CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE nutrition_platform;

CREATE TABLE IF NOT EXISTS app_users (
    user_id            BIGINT AUTO_INCREMENT PRIMARY KEY,
    full_name          VARCHAR(180) NOT NULL,
    email              VARCHAR(254),
    phone              VARCHAR(32),
    -- salted hash produced by the application; the plain password is never stored.
    password_hash      VARCHAR(255) NOT NULL,
    -- member = end user; data_editor = prepares data inside a release; reviewer = records review
    -- decisions on releases and criteria; administrator = system administration and publishing.
        account_role       VARCHAR(30) NOT NULL DEFAULT 'member'
                       CHECK (account_role IN ('member','data_editor','reviewer','administrator')),
    -- pending = registered but not yet confirmed; suspended = blocked by an administrator;
    -- closed = account ended (the row is kept, not deleted).
    account_status     VARCHAR(20) NOT NULL DEFAULT 'active'
                       CHECK (account_status IN ('active','suspended','pending','closed')),
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT app_users_contact_required CHECK (email IS NOT NULL OR phone IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE UNIQUE INDEX ux_app_users_email
    ON app_users (email);
CREATE UNIQUE INDEX ux_app_users_phone
    ON app_users (phone);

CREATE TABLE IF NOT EXISTS measurement_units (
    unit_id            BIGINT AUTO_INCREMENT PRIMARY KEY,
    unit_code          VARCHAR(30) NOT NULL UNIQUE,
    name_ar            VARCHAR(100) NOT NULL,
    name_en            VARCHAR(100),
    symbol             VARCHAR(30) NOT NULL,
    dimension          VARCHAR(20) NOT NULL
                       CHECK (dimension IN ('mass','volume','count','energy','length','pressure','time',
                                            'mass_concentration','molar_concentration','percentage','ratio',
                                            'rate','biological_activity','other')),
    -- multiply a value in this unit by this factor to get the base unit (1 for a base unit).
    factor_to_base     NUMERIC(20,8) NOT NULL DEFAULT 1 CHECK (factor_to_base > 0),
    -- the unit this one converts to (itself for a base unit); same dimension, see the FK below.
    base_unit_code     VARCHAR(30) NOT NULL,
    FOREIGN KEY (base_unit_code, dimension) REFERENCES measurement_units(unit_code, dimension),
    is_active          BOOLEAN NOT NULL DEFAULT TRUE,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE (unit_code, dimension)  -- target of the composite self-FK above
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS data_sources (
    data_source_id     BIGINT AUTO_INCREMENT PRIMARY KEY,
    -- stable short code of the source/standard (organisation + table or edition); NULL if none.
    source_code        VARCHAR(80),          -- stable identity of a standard/source
    source_name        VARCHAR(220) NOT NULL,
    -- name of the publishing organisation (free text); publisher_type classifies it.
    publisher          VARCHAR(220),         -- name of the publishing body
    publisher_type     VARCHAR(24) NOT NULL DEFAULT 'other'
                       CHECK (publisher_type IN ('government','international_body','professional_society',
                                                 'academic','commercial','internal','other')),
    description        TEXT,
    source_type        VARCHAR(24) NOT NULL DEFAULT 'other'
                       CHECK (source_type IN ('food_database','nutrient_reference','guideline','literature','other')),
    publication_year   SMALLINT CHECK (publication_year BETWEEN 1900 AND 2100),
    source_url         TEXT,
    -- the formatted bibliographic citation, as it should be printed in reports.
    citation_text      TEXT,
    -- date an editor last consulted the source (matters for web sources that change).
    accessed_on        DATE,
    -- terms under which the source may be reused.
    license_note       TEXT,
        created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE UNIQUE INDEX ux_data_sources_source_code
    ON data_sources (source_code);

CREATE TABLE IF NOT EXISTS data_releases (
    data_release_id    BIGINT AUTO_INCREMENT PRIMARY KEY,
    data_source_id     BIGINT NOT NULL,
    FOREIGN KEY (data_source_id) REFERENCES data_sources(data_source_id),
    -- the source's own label for this edition (a year or version number).
    version_label      VARCHAR(100) NOT NULL,
    -- date the SOURCE published this edition (not when it was loaded here).
    release_date       DATE,
    -- when this release was loaded into the platform.
    imported_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    release_status     VARCHAR(20) NOT NULL DEFAULT 'draft'
                       CHECK (release_status IN ('draft','in_review','approved','published','rejected','archived')),
    notes              TEXT,
        -- when the release became readable by the Engine; see the CHECKs below.
    published_at       DATETIME,
    UNIQUE (data_source_id, version_label),
    CHECK (release_status <> 'published' OR published_at IS NOT NULL),
    CHECK (release_status IN ('published','archived') OR published_at IS NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_data_releases_status ON data_releases(release_status, imported_at DESC);

CREATE TABLE IF NOT EXISTS nutrition_profiles (
    user_id            BIGINT PRIMARY KEY,
    FOREIGN KEY (user_id) REFERENCES app_users(user_id) ON DELETE CASCADE,
    -- the Engine derives age from this; without it age-scoped criteria cannot be applied.
    date_of_birth      DATE,
    sex                VARCHAR(12) NOT NULL DEFAULT 'unspecified'
                       CHECK (sex IN ('female','male','unspecified')),
    -- physical activity class used for energy-requirement estimates.
    activity_level     VARCHAR(20) NOT NULL DEFAULT 'moderate'
                       CHECK (activity_level IN ('sedentary','light','moderate','active','very_active')),
    physiological_state VARCHAR(12) NOT NULL DEFAULT 'none'
                       CHECK (physiological_state IN ('none','pregnancy','lactation')),
    nutrition_goal     VARCHAR(16) NOT NULL DEFAULT 'balanced'
                       CHECK (nutrition_goal IN ('balanced','maintain','weight_loss','weight_gain','therapeutic','other')),
    dietary_pattern    VARCHAR(20)           -- eating pattern; NULL = not stated. Religious/ethical exclusions of
                       CHECK (dietary_pattern IN ('omnivore','vegetarian','vegan','pescatarian','flexitarian','other')),
                                             -- specific foods (e.g. pork) go in user_food_preferences as 'avoid'.
    -- the user's wish; plan generation uses it as the default number of meals per day.
    preferred_meals_per_day SMALLINT CHECK (preferred_meals_per_day BETWEEN 2 AND 8),
    -- free notes; never read by the Engine.
    profile_notes      TEXT,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT np_state_requires_female CHECK (physiological_state = 'none' OR sex = 'female')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS health_conditions (
    health_condition_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    -- stable short code used for seeding and import; NULL if the condition has none.
    condition_code     VARCHAR(80) UNIQUE,
    name_ar            VARCHAR(180) NOT NULL,
    name_en            VARCHAR(180),
    condition_category VARCHAR(24) NOT NULL DEFAULT 'other'
                       CHECK (condition_category IN ('allergy','metabolic','endocrine','cardiovascular','renal',
                                                     'hepatic','gastrointestinal','musculoskeletal','hematological',
                                                     'oncological','nutritional_deficiency','other')),
    description        TEXT,
    is_active          BOOLEAN NOT NULL DEFAULT TRUE,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE (health_condition_id, condition_category)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS user_health_conditions (
    user_condition_id  BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id            BIGINT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES app_users(user_id) ON DELETE CASCADE,
    health_condition_id BIGINT NOT NULL,
    condition_category VARCHAR(24) NOT NULL,   -- copied from health_conditions; enforced by the composite FK
    FOREIGN KEY (health_condition_id, condition_category)
        REFERENCES health_conditions(health_condition_id, condition_category),
    allergen_id        BIGINT,                 -- non-NULL exactly when condition_category = 'allergy'
    disease_stage_id   BIGINT,                 -- current clinical stage; composite FK added after disease_stages
    condition_status   VARCHAR(20) NOT NULL DEFAULT 'current'
                       CHECK (condition_status IN ('current','historical','suspected','resolved')),
    -- date of diagnosis; must be NULL for a 'suspected' condition.
    diagnosed_on       DATE,
    -- date the condition ended; required for 'resolved', NULL for 'current' / 'suspected'.
    resolved_on        DATE,
    severity           VARCHAR(10) CHECK (severity IN ('mild','moderate','severe')),
    notes              TEXT,
    -- who entered the row (the user, or an administrator on their behalf); NULL = unknown.
    recorded_by        BIGINT,
    FOREIGN KEY (recorded_by) REFERENCES app_users(user_id),
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    -- Uniqueness key for non-allergy records: the condition id; NULL for allergy records
    -- (they are made unique per allergen by ux_user_health_conditions_user_allergen below).
    condition_key      BIGINT GENERATED ALWAYS AS
                       (CASE WHEN allergen_id IS NULL THEN health_condition_id END) STORED,
    UNIQUE (user_id, condition_key),
    CONSTRAINT uhc_dates_order CHECK (resolved_on IS NULL OR diagnosed_on IS NULL OR resolved_on >= diagnosed_on),
    CONSTRAINT uhc_resolved_consistency CHECK (
        (condition_status IN ('current','suspected') AND resolved_on IS NULL)
        OR (condition_status = 'resolved' AND resolved_on IS NOT NULL)
        OR condition_status = 'historical'
    ),
    CONSTRAINT uhc_suspected_undiagnosed CHECK (condition_status <> 'suspected' OR diagnosed_on IS NULL),
    CONSTRAINT uhc_allergy_matches_category CHECK ((condition_category = 'allergy') = (allergen_id IS NOT NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_user_health_conditions_user ON user_health_conditions(user_id, condition_status);

CREATE TABLE IF NOT EXISTS health_indicators (
    health_indicator_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    -- uppercase code (e.g. 'EGFR'); also used inside applicability_conditions JSON (convention F).
    indicator_code     VARCHAR(80) NOT NULL UNIQUE,
    name_ar            VARCHAR(180) NOT NULL,
    name_en            VARCHAR(180),
    -- laboratory = blood/urine tests; vital_sign = e.g. blood pressure, pulse;
    -- anthropometric = e.g. weight, height, waist.
    indicator_type     VARCHAR(24) NOT NULL
                       CHECK (indicator_type IN ('laboratory','vital_sign','anthropometric','other')),
    default_unit_id    BIGINT,
    FOREIGN KEY (default_unit_id) REFERENCES measurement_units(unit_id),
    value_kind         VARCHAR(12) NOT NULL DEFAULT 'numeric'
                       CHECK (value_kind IN ('numeric','text')),
    description        TEXT,
    is_active          BOOLEAN NOT NULL DEFAULT TRUE,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE (health_indicator_id, value_kind),
    CONSTRAINT hi_unit_matches_kind CHECK (
        (value_kind = 'numeric' AND default_unit_id IS NOT NULL)
        OR (value_kind = 'text' AND default_unit_id IS NULL)
    ),
    CONSTRAINT hi_code_format CHECK (REGEXP_LIKE(indicator_code, '^[A-Z][A-Z0-9_]*$', 'c'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS health_observations (
    observation_id     BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id            BIGINT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES app_users(user_id) ON DELETE CASCADE,
    health_indicator_id BIGINT NOT NULL,
    value_kind         VARCHAR(12) NOT NULL CHECK (value_kind IN ('numeric','text')),
    FOREIGN KEY (health_indicator_id, value_kind)
        REFERENCES health_indicators(health_indicator_id, value_kind),
    value_numeric      NUMERIC(18,6),
    value_text         TEXT,
    unit_id            BIGINT,
    FOREIGN KEY (unit_id) REFERENCES measurement_units(unit_id),
    -- when the measurement was TAKEN (not when it was entered; that is created_at).
    measured_at        DATETIME NOT NULL,
    -- where the value came from: user = typed by the user; laboratory = lab report;
    -- practitioner = clinician; imported = bulk import; other. recorded_by says who entered it.
    observation_source VARCHAR(20) NOT NULL DEFAULT 'user'
                       CHECK (observation_source IN ('user','laboratory','practitioner','imported','other')),
    notes              TEXT,
    -- who entered the row (the user, or an administrator on their behalf); NULL = unknown.
    recorded_by        BIGINT,
    FOREIGN KEY (recorded_by) REFERENCES app_users(user_id),
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ho_value_shape CHECK (
        (value_kind = 'numeric' AND value_numeric IS NOT NULL AND value_text IS NULL AND unit_id IS NOT NULL)
        OR
        (value_kind = 'text' AND value_text IS NOT NULL AND value_numeric IS NULL AND unit_id IS NULL)
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_health_observations_user_date
    ON health_observations(user_id, measured_at DESC);
CREATE INDEX ix_health_observations_indicator
    ON health_observations(health_indicator_id, measured_at DESC);

CREATE TABLE IF NOT EXISTS food_groups (
    food_group_id      BIGINT AUTO_INCREMENT PRIMARY KEY,
    -- NULL = top-level group.
    parent_group_id    BIGINT,
    FOREIGN KEY (parent_group_id) REFERENCES food_groups(food_group_id),
    group_code         VARCHAR(80) NOT NULL UNIQUE,
    name_ar            VARCHAR(150) NOT NULL,
    name_en            VARCHAR(150),
    description        TEXT,
    -- sort position among groups with the same parent (lower first).
    display_order      INTEGER NOT NULL DEFAULT 0,
    is_active          BOOLEAN NOT NULL DEFAULT TRUE,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS food_items (
    food_item_id       BIGINT AUTO_INCREMENT PRIMARY KEY,
    -- stable code used for import and matching; NULL if the item has none.
    food_code          VARCHAR(100) UNIQUE,
    name_ar            VARCHAR(200) NOT NULL,
    name_en            VARCHAR(200),
    food_group_id      BIGINT,
    FOREIGN KEY (food_group_id) REFERENCES food_groups(food_group_id),
    description        TEXT,
    data_release_id    BIGINT NOT NULL,
    FOREIGN KEY (data_release_id) REFERENCES data_releases(data_release_id),
    is_active          BOOLEAN NOT NULL DEFAULT TRUE,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_food_items_group ON food_items(food_group_id, is_active);
CREATE INDEX ix_food_items_name_ar ON food_items(name_ar);
CREATE INDEX ix_food_items_release ON food_items(data_release_id);

CREATE TABLE IF NOT EXISTS nutrients (
    nutrient_id        BIGINT AUTO_INCREMENT PRIMARY KEY,
    -- uppercase code; it is the key of plan_meal_items.planned_nutrients and may appear in
    -- applicability_conditions JSON (convention F).
    nutrient_code      VARCHAR(80) NOT NULL UNIQUE,
    name_ar            VARCHAR(150) NOT NULL,
    name_en            VARCHAR(150),
    nutrient_group     VARCHAR(20) NOT NULL
                       CHECK (nutrient_group IN ('energy','protein','carbohydrate','fat','fiber',
                                                 'vitamin','mineral','electrolyte','water_fluid','other')),
    unit_id            BIGINT NOT NULL,
    FOREIGN KEY (unit_id) REFERENCES measurement_units(unit_id),
    description        TEXT,
    is_active          BOOLEAN NOT NULL DEFAULT TRUE,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT nut_code_format CHECK (REGEXP_LIKE(nutrient_code, '^[A-Z][A-Z0-9_]*$', 'c'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS food_nutrient_values (
    food_nutrient_value_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    food_item_id       BIGINT NOT NULL,
    FOREIGN KEY (food_item_id) REFERENCES food_items(food_item_id) ON DELETE CASCADE,
    nutrient_id        BIGINT NOT NULL,
    FOREIGN KEY (nutrient_id) REFERENCES nutrients(nutrient_id),
    food_state         VARCHAR(20) NOT NULL DEFAULT 'raw'
                       CHECK (food_state IN ('raw','cooked','dried','frozen','canned','other')),
    nutrient_amount    NUMERIC(18,8) NOT NULL CHECK (nutrient_amount >= 0),
    basis_g            NUMERIC(10,3) NOT NULL DEFAULT 100 CHECK (basis_g > 0),
    data_release_id    BIGINT NOT NULL,
    FOREIGN KEY (data_release_id) REFERENCES data_releases(data_release_id),
    -- editor's remark on the reliability of this single value (e.g. estimated, imputed).
    quality_note       TEXT,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (food_item_id, nutrient_id, food_state, basis_g, data_release_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_food_nutrient_food ON food_nutrient_values(food_item_id, food_state);
CREATE INDEX ix_food_nutrient_nutrient ON food_nutrient_values(nutrient_id);
CREATE INDEX ix_food_nutrient_release ON food_nutrient_values(data_release_id);

CREATE TABLE IF NOT EXISTS food_portions (
    food_portion_id    BIGINT AUTO_INCREMENT PRIMARY KEY,
    food_item_id       BIGINT NOT NULL,
    FOREIGN KEY (food_item_id) REFERENCES food_items(food_item_id) ON DELETE CASCADE,
    unit_id            BIGINT NOT NULL,
    FOREIGN KEY (unit_id) REFERENCES measurement_units(unit_id),
    portion_label_ar   VARCHAR(120) NOT NULL,
    portion_label_en   VARCHAR(120),
    portion_quantity   NUMERIC(12,4) NOT NULL DEFAULT 1 CHECK (portion_quantity > 0),
    food_state         VARCHAR(20) NOT NULL DEFAULT 'raw'
                       CHECK (food_state IN ('raw','cooked','dried','frozen','canned','other')),
    grams_equivalent   NUMERIC(12,4) NOT NULL CHECK (grams_equivalent > 0),
    data_release_id    BIGINT NOT NULL,
    FOREIGN KEY (data_release_id) REFERENCES data_releases(data_release_id),
    is_default         BOOLEAN NOT NULL DEFAULT FALSE,
    default_key        TINYINT GENERATED ALWAYS AS (CASE WHEN is_default THEN 1 END) STORED,
    UNIQUE (food_item_id, unit_id, portion_quantity, food_state, data_release_id),
    UNIQUE (food_item_id, data_release_id, default_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_food_portions_release ON food_portions(data_release_id);

CREATE TABLE IF NOT EXISTS dishes (
    dish_id            BIGINT AUTO_INCREMENT PRIMARY KEY,
    dish_code          VARCHAR(80) UNIQUE,
    name_ar            VARCHAR(180) NOT NULL,
    name_en            VARCHAR(180),
    description        TEXT,
    is_active          BOOLEAN NOT NULL DEFAULT TRUE,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS recipes (
    recipe_id          BIGINT AUTO_INCREMENT PRIMARY KEY,
    dish_id            BIGINT NOT NULL,
    FOREIGN KEY (dish_id) REFERENCES dishes(dish_id),
    recipe_title_ar    VARCHAR(200) NOT NULL,
    recipe_title_en    VARCHAR(200),
    version_no         INTEGER NOT NULL DEFAULT 1 CHECK (version_no > 0),
    -- number of servings the recipe makes; nutrients per serving = total / yield_servings.
    yield_servings     NUMERIC(10,3) NOT NULL DEFAULT 1 CHECK (yield_servings > 0),
    -- total weight of the finished dish in grams; can differ from the sum of the raw
    -- ingredient weights because cooking gains or loses water.
    yield_weight_g     NUMERIC(12,3) CHECK (yield_weight_g > 0),
    preparation_text   TEXT,
    data_release_id    BIGINT NOT NULL,
    FOREIGN KEY (data_release_id) REFERENCES data_releases(data_release_id),
    approval_status    VARCHAR(20) NOT NULL DEFAULT 'draft'
                       CHECK (approval_status IN ('draft','in_review','approved','rejected')),
    is_active          BOOLEAN NOT NULL DEFAULT TRUE,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE (dish_id, version_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_recipes_dish ON recipes(dish_id, is_active, approval_status);
CREATE INDEX ix_recipes_release ON recipes(data_release_id);

CREATE TABLE IF NOT EXISTS recipe_ingredients (
    recipe_ingredient_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    recipe_id          BIGINT NOT NULL,
    FOREIGN KEY (recipe_id) REFERENCES recipes(recipe_id) ON DELETE CASCADE,
    -- order in which the ingredient is listed.
    sequence_no        SMALLINT NOT NULL CHECK (sequence_no > 0),
    food_item_id       BIGINT NOT NULL,
    FOREIGN KEY (food_item_id) REFERENCES food_items(food_item_id),
    quantity           NUMERIC(12,4) NOT NULL CHECK (quantity > 0),
    unit_id            BIGINT NOT NULL,
    FOREIGN KEY (unit_id) REFERENCES measurement_units(unit_id),
    weight_g           NUMERIC(12,4) NOT NULL CHECK (weight_g > 0),
    food_state         VARCHAR(20) NOT NULL DEFAULT 'raw'
                       CHECK (food_state IN ('raw','cooked','dried','frozen','canned','other')),
    -- how the ingredient is prepared (e.g. chopped, peeled); information only.
    preparation_note   TEXT,
    UNIQUE (recipe_id, sequence_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_recipe_ingredients_recipe ON recipe_ingredients(recipe_id);
CREATE INDEX ix_recipe_ingredients_food ON recipe_ingredients(food_item_id);

CREATE TABLE IF NOT EXISTS data_audit_events (
    audit_event_id     BIGINT AUTO_INCREMENT PRIMARY KEY,
    event_type         VARCHAR(20) NOT NULL
                       CHECK (event_type IN ('import','change','review','publish','archive')),
    data_release_id    BIGINT,
    FOREIGN KEY (data_release_id) REFERENCES data_releases(data_release_id),
    -- the user who performed the action.
    actor_user_id      BIGINT NOT NULL,
    FOREIGN KEY (actor_user_id) REFERENCES app_users(user_id),
    entity_type        VARCHAR(40)
                       CHECK (entity_type IN ('data_sources','data_releases','measurement_units','health_conditions',
                                              'health_indicators','disease_stages','nutrients','food_groups',
                                              'food_items','food_nutrient_values','food_portions','food_allergens',
                                              'allergens','dishes','recipes','recipe_ingredients',
                                              'nutrient_criteria','indicator_criteria')),
    -- primary key of the audited row in the table named by entity_type.
    entity_id          BIGINT,
    action_name        VARCHAR(10)
                       CHECK (action_name IN ('create','update','delete')),
    review_decision    VARCHAR(20)
                       CHECK (review_decision IN ('approved','rejected','needs_changes')),
    -- free-text remark of the actor, e.g. the reason for a review decision.
    comments           TEXT,
    -- JSON copy of the audited row before / after a 'change' event (NULL for other events).
    old_data           JSON,
    new_data           JSON,
    -- when the event happened.
    event_at           DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT dae_entity_pair CHECK ((entity_type IS NULL AND entity_id IS NULL) OR
                                      (entity_type IS NOT NULL AND entity_id IS NOT NULL)),
    CONSTRAINT dae_release_required CHECK (event_type = 'change' OR data_release_id IS NOT NULL),
    CONSTRAINT dae_review_decision CHECK ((event_type = 'review') = (review_decision IS NOT NULL)),
    CONSTRAINT dae_change_shape CHECK ((event_type = 'change') = (action_name IS NOT NULL)),
    CONSTRAINT dae_change_has_entity CHECK (event_type <> 'change' OR entity_type IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_data_audit_release_date ON data_audit_events(data_release_id, event_at DESC);
CREATE INDEX ix_data_audit_entity ON data_audit_events(entity_type, entity_id, event_at DESC);

CREATE TABLE IF NOT EXISTS user_food_preferences (
    user_food_preference_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id            BIGINT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES app_users(user_id) ON DELETE CASCADE,
    food_item_id       BIGINT,
    FOREIGN KEY (food_item_id) REFERENCES food_items(food_item_id),
    dish_id            BIGINT,
    FOREIGN KEY (dish_id) REFERENCES dishes(dish_id),
    preference_type    VARCHAR(10) NOT NULL
                       CHECK (preference_type IN ('like','dislike','avoid')),
    notes              TEXT,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CHECK ((food_item_id IS NOT NULL AND dish_id IS NULL) OR
           (food_item_id IS NULL AND dish_id IS NOT NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE UNIQUE INDEX ux_user_food_preference_food
    ON user_food_preferences(user_id, food_item_id);
CREATE UNIQUE INDEX ux_user_food_preference_dish
    ON user_food_preferences(user_id, dish_id);

CREATE TABLE IF NOT EXISTS allergens (
    allergen_id        BIGINT AUTO_INCREMENT PRIMARY KEY,
    allergen_code      VARCHAR(80) UNIQUE,
    name_ar            VARCHAR(150) NOT NULL,
    name_en            VARCHAR(150),
    description        TEXT,
    is_active          BOOLEAN NOT NULL DEFAULT TRUE,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS food_allergens (
    food_allergen_id   BIGINT AUTO_INCREMENT PRIMARY KEY,
    food_item_id       BIGINT NOT NULL,
    FOREIGN KEY (food_item_id) REFERENCES food_items(food_item_id) ON DELETE CASCADE,
    allergen_id        BIGINT NOT NULL,
    FOREIGN KEY (allergen_id) REFERENCES allergens(allergen_id),
    presence_type      VARCHAR(20) NOT NULL
                       CHECK (presence_type IN ('contains','may_contain','derived_from')),
    data_release_id    BIGINT NOT NULL,
    FOREIGN KEY (data_release_id) REFERENCES data_releases(data_release_id),
    notes              TEXT,
    UNIQUE (food_item_id, allergen_id, presence_type, data_release_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_food_allergens_allergen ON food_allergens(allergen_id);
CREATE INDEX ix_food_allergens_release ON food_allergens(data_release_id);

CREATE INDEX ix_user_health_conditions_allergen
    ON user_health_conditions(allergen_id);
CREATE UNIQUE INDEX ux_user_health_conditions_user_allergen
    ON user_health_conditions(user_id, allergen_id);
ALTER TABLE user_health_conditions
    ADD CONSTRAINT fk_user_health_conditions_allergen
    FOREIGN KEY (allergen_id) REFERENCES allergens(allergen_id);

CREATE TABLE IF NOT EXISTS nutrition_plans (
    nutrition_plan_id  BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id            BIGINT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES app_users(user_id) ON DELETE CASCADE,
    plan_name          VARCHAR(200) NOT NULL,
    plan_objective     VARCHAR(16) NOT NULL
                       CHECK (plan_objective IN ('balanced','maintain','weight_loss','weight_gain','therapeutic','other')),
    -- draft = being built; active = in use; paused = temporarily stopped;
    -- completed = period ended; archived = kept for history only.
    plan_status        VARCHAR(20) NOT NULL DEFAULT 'draft'
                       CHECK (plan_status IN ('draft','active','paused','completed','archived')),
    -- plan period; end_date NULL = open-ended.
    start_date         DATE NOT NULL,
    end_date           DATE,
    -- label of the Engine / algorithm version that generated the plan; used to explain old plans.
    algorithm_version  VARCHAR(80),
    notes              TEXT,
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CHECK (end_date IS NULL OR end_date >= start_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_nutrition_plans_user_dates ON nutrition_plans(user_id, start_date DESC, plan_status);

CREATE TABLE IF NOT EXISTS plan_meals (
    plan_meal_id       BIGINT AUTO_INCREMENT PRIMARY KEY,
    nutrition_plan_id  BIGINT NOT NULL,
    FOREIGN KEY (nutrition_plan_id) REFERENCES nutrition_plans(nutrition_plan_id) ON DELETE CASCADE,
    scheduled_date     DATE NOT NULL,
    meal_type          VARCHAR(20) NOT NULL
                       CHECK (meal_type IN ('breakfast','morning_snack','lunch','afternoon_snack','dinner','other')),
    -- order of the meal within the day; tells apart two meals of the same type (e.g. two snacks).
    sequence_no        SMALLINT NOT NULL DEFAULT 1 CHECK (sequence_no > 0),
    -- energy goal of this meal; compare with the sum of its items' planned_energy_kcal.
    target_energy_kcal NUMERIC(12,3) CHECK (target_energy_kcal >= 0),
    user_notes         TEXT,
    UNIQUE (nutrition_plan_id, scheduled_date, sequence_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_plan_meals_date ON plan_meals(nutrition_plan_id, scheduled_date);

CREATE TABLE IF NOT EXISTS plan_meal_items (
    plan_meal_item_id  BIGINT AUTO_INCREMENT PRIMARY KEY,
    plan_meal_id       BIGINT NOT NULL,
    FOREIGN KEY (plan_meal_id) REFERENCES plan_meals(plan_meal_id) ON DELETE CASCADE,
    food_item_id       BIGINT,
    FOREIGN KEY (food_item_id) REFERENCES food_items(food_item_id),
    recipe_id          BIGINT,
    FOREIGN KEY (recipe_id) REFERENCES recipes(recipe_id),
    planned_quantity   NUMERIC(12,4) NOT NULL CHECK (planned_quantity > 0),
    unit_id            BIGINT NOT NULL,
    FOREIGN KEY (unit_id) REFERENCES measurement_units(unit_id),
    planned_weight_g   NUMERIC(12,4) NOT NULL CHECK (planned_weight_g > 0),
    planned_energy_kcal NUMERIC(14,4) NOT NULL CHECK (planned_energy_kcal >= 0),
    planned_nutrients  JSON NOT NULL DEFAULT ('{}'),
    actual_food_item_id BIGINT,
    FOREIGN KEY (actual_food_item_id) REFERENCES food_items(food_item_id),
    actual_recipe_id   BIGINT,
    FOREIGN KEY (actual_recipe_id) REFERENCES recipes(recipe_id),
    actual_quantity    NUMERIC(12,4) CHECK (actual_quantity IS NULL OR actual_quantity > 0),
    actual_unit_id     BIGINT,
    FOREIGN KEY (actual_unit_id) REFERENCES measurement_units(unit_id),
    actual_weight_g    NUMERIC(12,4) CHECK (actual_weight_g IS NULL OR actual_weight_g > 0),
    consumption_status VARCHAR(20) NOT NULL DEFAULT 'not_recorded'
                       CHECK (consumption_status IN ('not_recorded','consumed','partial','skipped')),
    consumed_at        DATETIME,
    user_note          TEXT,
    CHECK ((food_item_id IS NOT NULL AND recipe_id IS NULL) OR
           (food_item_id IS NULL AND recipe_id IS NOT NULL)),
    CHECK ((actual_food_item_id IS NULL AND actual_recipe_id IS NULL) OR
           (actual_food_item_id IS NOT NULL AND actual_recipe_id IS NULL) OR
           (actual_food_item_id IS NULL AND actual_recipe_id IS NOT NULL)),
    CONSTRAINT pmi_planned_nutrients_shape CHECK (
        JSON_SCHEMA_VALID('{"type":"object","additionalProperties":{"type":"number","minimum":0}}', planned_nutrients)
    ),
    CONSTRAINT pmi_actual_measure_complete CHECK (
        (actual_quantity IS NULL AND actual_unit_id IS NULL AND actual_weight_g IS NULL)
        OR (actual_quantity IS NOT NULL AND actual_unit_id IS NOT NULL AND actual_weight_g IS NOT NULL)
    ),
    CONSTRAINT pmi_substitute_needs_measure CHECK (
        (actual_food_item_id IS NULL AND actual_recipe_id IS NULL) OR actual_quantity IS NOT NULL
    ),
    CONSTRAINT pmi_actuals_only_when_eaten CHECK (
        consumption_status IN ('consumed','partial')
        OR (consumed_at IS NULL AND actual_quantity IS NULL
            AND actual_food_item_id IS NULL AND actual_recipe_id IS NULL)
    ),
    CONSTRAINT pmi_partial_needs_amount CHECK (consumption_status <> 'partial' OR actual_quantity IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_plan_meal_items_meal ON plan_meal_items(plan_meal_id);

CREATE TABLE IF NOT EXISTS disease_stages (
    disease_stage_id   BIGINT AUTO_INCREMENT PRIMARY KEY,
    health_condition_id BIGINT NOT NULL,
    FOREIGN KEY (health_condition_id) REFERENCES health_conditions(health_condition_id),
    classification_system VARCHAR(60) NOT NULL,
    -- the source's own label of the stage (e.g. 'G3a', 'II').
    stage_code         VARCHAR(60) NOT NULL,      -- e.g. 'G3a'
    name_ar            VARCHAR(180) NOT NULL,
    name_en            VARCHAR(180),
    stage_definition_notes TEXT,                   -- source wording; structured thresholds are in indicator_criteria
    -- sort position of the stage inside its classification system (lower = earlier);
    -- stage_code strings such as G3a / G3b do not sort reliably.
    display_order      INTEGER NOT NULL DEFAULT 0,
    data_source_id     BIGINT NOT NULL,
    FOREIGN KEY (data_source_id) REFERENCES data_sources(data_source_id),
    created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE (health_condition_id, classification_system, stage_code),
    UNIQUE (disease_stage_id, health_condition_id),
    CONSTRAINT ds_classification_code CHECK (REGEXP_LIKE(classification_system, '^[a-z0-9_]+$', 'c'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX ix_user_health_conditions_stage
    ON user_health_conditions(disease_stage_id, health_condition_id);
ALTER TABLE user_health_conditions
    ADD CONSTRAINT fk_user_health_conditions_stage
    FOREIGN KEY (disease_stage_id, health_condition_id)
    REFERENCES disease_stages(disease_stage_id, health_condition_id);

CREATE TABLE IF NOT EXISTS nutrient_criteria (
    nutrient_criterion_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    data_release_id   BIGINT NOT NULL,
    FOREIGN KEY (data_release_id) REFERENCES data_releases(data_release_id),
    -- stable identifier of the criterion within its source; the same code appears again in a newer release.
    criterion_code    VARCHAR(100) NOT NULL,
    nutrient_id       BIGINT NOT NULL,
    FOREIGN KEY (nutrient_id) REFERENCES nutrients(nutrient_id),

    health_condition_id BIGINT,
    FOREIGN KEY (health_condition_id) REFERENCES health_conditions(health_condition_id),
    disease_stage_id  BIGINT,
    FOREIGN KEY (disease_stage_id, health_condition_id)
        REFERENCES disease_stages(disease_stage_id, health_condition_id),

    intake_reference_type VARCHAR(20)
                      CHECK (intake_reference_type IN ('ear','rda','ai','ul','amdr',
                                                       'guideline_target','guideline_limit','other')),
    relationship_type VARCHAR(40)
                      CHECK (relationship_type IN (
                          'increase_or_ensure_adequacy',
                          'limit_or_reduce',
                          'modify_type_source_or_distribution',
                          'monitor',
                          'no_specific_recommendation',
                          'insufficient_or_conflicting_evidence')),
    -- the recommendation in words, as stated by the source.
    recommendation_text TEXT,

    value_min         NUMERIC(18,6) CHECK (value_min >= 0),
    target_value      NUMERIC(18,6) CHECK (target_value >= 0),
    value_max         NUMERIC(18,6) CHECK (value_max >= 0),
    upper_limit_value NUMERIC(18,6) CHECK (upper_limit_value >= 0),
    unit_id           BIGINT,
    FOREIGN KEY (unit_id) REFERENCES measurement_units(unit_id),
    value_basis       VARCHAR(36)
                      CHECK (value_basis IN (
                          'per_day','per_week','per_kg_body_weight_per_day',
                          'percent_of_total_energy','per_1000_kcal','per_meal',
                          'per_test','other')),

    age_min_months    INTEGER CHECK (age_min_months >= 0),
    age_max_months    INTEGER CHECK (age_max_months >= 0),
    sex               VARCHAR(6) CHECK (sex IN ('female','male')),
    physiological_state VARCHAR(12) CHECK (physiological_state IN ('pregnancy','lactation')),

    conditions_match  VARCHAR(8) NOT NULL DEFAULT 'all'
                      CHECK (conditions_match IN ('all','any')),
    applicability_conditions JSON,
    -- exceptions_and_cautions = when the criterion does NOT apply or needs care;
    -- rationale = why the source makes this recommendation.
    exceptions_and_cautions TEXT,
    rationale         TEXT,

    -- where to find the criterion in the source (page, table or section).
    source_location   VARCHAR(150),
    evidence_grade    VARCHAR(20)
                      CHECK (evidence_grade IN ('high','moderate','low','very_low','expert_consensus')),
    review_status     VARCHAR(20) NOT NULL DEFAULT 'draft'
                      CHECK (review_status IN ('draft','in_review','approved','rejected')),
    created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    -- The same criterion_code may exist in several releases (new version = new release).
    UNIQUE (data_release_id, criterion_code),

    CONSTRAINT nc_stage_needs_condition CHECK (disease_stage_id IS NULL OR health_condition_id IS NOT NULL),
    CONSTRAINT nc_context_shape CHECK (
        (health_condition_id IS NULL AND relationship_type IS NULL AND intake_reference_type IS NOT NULL)
        OR
        (health_condition_id IS NOT NULL AND (relationship_type IS NOT NULL OR review_status = 'draft'))
    ),
    CONSTRAINT nc_population_has_value CHECK (
        health_condition_id IS NOT NULL
        OR value_min IS NOT NULL OR target_value IS NOT NULL
        OR value_max IS NOT NULL OR upper_limit_value IS NOT NULL
    ),
    CONSTRAINT nc_guidance_has_content CHECK (
        health_condition_id IS NULL
        OR relationship_type IN ('no_specific_recommendation','insufficient_or_conflicting_evidence')
        OR recommendation_text IS NOT NULL
        OR value_min IS NOT NULL OR target_value IS NOT NULL
        OR value_max IS NOT NULL OR upper_limit_value IS NOT NULL
    ),
    CONSTRAINT nc_value_order CHECK (
        (value_min IS NULL OR target_value IS NULL OR value_min <= target_value)
        AND (target_value IS NULL OR value_max IS NULL OR target_value <= value_max)
        AND (value_min IS NULL OR value_max IS NULL OR value_min <= value_max)
    ),
    CONSTRAINT nc_unit_and_basis CHECK (
        (value_min IS NULL AND target_value IS NULL AND value_max IS NULL AND upper_limit_value IS NULL)
        OR (unit_id IS NOT NULL AND value_basis IS NOT NULL)
    ),
    CONSTRAINT nc_reference_type_values CHECK (
        (intake_reference_type IS NULL OR intake_reference_type NOT IN ('ear','rda','ai')
            OR target_value IS NOT NULL)
        AND (intake_reference_type IS NULL OR intake_reference_type <> 'amdr'
            OR (value_min IS NOT NULL AND value_max IS NOT NULL))
        AND (intake_reference_type IS NULL OR intake_reference_type <> 'ul'
            OR (upper_limit_value IS NOT NULL AND target_value IS NULL
                AND value_min IS NULL AND value_max IS NULL))
    ),
    CONSTRAINT nc_upper_limit_only_for_ul CHECK (
        upper_limit_value IS NULL OR intake_reference_type <=> 'ul'
    ),
    CONSTRAINT nc_state_implies_female CHECK (physiological_state IS NULL OR sex IS NULL OR sex = 'female'),
    CONSTRAINT nc_age_order CHECK (age_max_months IS NULL OR age_min_months IS NULL OR age_max_months >= age_min_months),
    CONSTRAINT nc_conditions_schema CHECK (
        applicability_conditions IS NULL OR JSON_SCHEMA_VALID('{
            "type": "array",
            "minItems": 1,
            "items": {
                "type": "object",
                "properties": {
                    "attribute": {"enum": ["health_indicator"]},
                    "code": {"type": "string", "minLength": 1},
                    "operator": {"enum": ["lt","lte","gt","gte","eq","neq"]},
                    "value": {"type": ["number","string"]},
                    "unit_code": {"type": "string", "minLength": 1}
                },
                "required": ["attribute","code","operator","value"],
                "additionalProperties": false
            }
        }', applicability_conditions)
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_nutrient_criteria_condition
    ON nutrient_criteria(health_condition_id, disease_stage_id, review_status);
CREATE INDEX ix_nutrient_criteria_stage_fk
    ON nutrient_criteria(disease_stage_id, health_condition_id);
CREATE INDEX ix_nutrient_criteria_nutrient
    ON nutrient_criteria(nutrient_id, health_condition_id);

CREATE TABLE IF NOT EXISTS indicator_criteria (
    indicator_criterion_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    data_release_id   BIGINT NOT NULL,
    FOREIGN KEY (data_release_id) REFERENCES data_releases(data_release_id),
    -- stable identifier of the criterion within its source; the same code appears again in a newer release.
    criterion_code    VARCHAR(100) NOT NULL,

    health_condition_id BIGINT NOT NULL,
    FOREIGN KEY (health_condition_id) REFERENCES health_conditions(health_condition_id),
    disease_stage_id  BIGINT,
    FOREIGN KEY (disease_stage_id, health_condition_id)
        REFERENCES disease_stages(disease_stage_id, health_condition_id),

    health_indicator_id BIGINT NOT NULL,
    value_kind        VARCHAR(12) NOT NULL CHECK (value_kind IN ('numeric','text')),
    FOREIGN KEY (health_indicator_id, value_kind)
        REFERENCES health_indicators(health_indicator_id, value_kind),
    -- diagnosis = defines the disease; staging = defines a stage; monitoring = value to follow over
    -- time; target_range = range the patient should reach; recommendation_modifier = value that changes
    -- a nutrition recommendation.
    indicator_purpose VARCHAR(30) NOT NULL
                      CHECK (indicator_purpose IN (
                          'diagnosis','staging','monitoring','target_range','recommendation_modifier')),

    value_min         NUMERIC(18,6),
    -- TRUE: value_min itself belongs to the range ('>='); FALSE: strictly greater ('>').
    -- max_inclusive works the same way for value_max.
    min_inclusive     BOOLEAN NOT NULL DEFAULT TRUE,
    value_max         NUMERIC(18,6),
    max_inclusive     BOOLEAN NOT NULL DEFAULT TRUE,
    -- for text indicators: the result that satisfies the criterion (e.g. 'negative'); compared with
    -- health_observations.value_text by exact, case-insensitive match, so keep ONE spelling per indicator.
    expected_text     VARCHAR(180),
    unit_id           BIGINT,
    FOREIGN KEY (unit_id) REFERENCES measurement_units(unit_id),

    age_min_months    INTEGER CHECK (age_min_months >= 0),
    age_max_months    INTEGER CHECK (age_max_months >= 0),
    sex               VARCHAR(6) CHECK (sex IN ('female','male')),
    physiological_state VARCHAR(12) CHECK (physiological_state IN ('pregnancy','lactation')),

    -- exceptions_and_cautions = when the criterion does NOT apply or needs care;
    -- rationale = why the source makes this recommendation.
    exceptions_and_cautions TEXT,
    rationale         TEXT,

    -- where to find the criterion in the source (page, table or section).
    source_location   VARCHAR(150),
    evidence_grade    VARCHAR(20)
                      CHECK (evidence_grade IN ('high','moderate','low','very_low','expert_consensus')),
    review_status     VARCHAR(20) NOT NULL DEFAULT 'draft'
                      CHECK (review_status IN ('draft','in_review','approved','rejected')),
    created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE (data_release_id, criterion_code),

    CONSTRAINT ic_value_shape CHECK (
        (value_kind = 'numeric' AND expected_text IS NULL AND unit_id IS NOT NULL
            AND (value_min IS NOT NULL OR value_max IS NOT NULL))
        OR
        (value_kind = 'text' AND expected_text IS NOT NULL
            AND value_min IS NULL AND value_max IS NULL AND unit_id IS NULL)
    ),
    CONSTRAINT ic_bounds CHECK (
        (value_min IS NULL OR value_max IS NULL OR value_min < value_max
            OR (value_min = value_max AND min_inclusive = TRUE AND max_inclusive = TRUE))
        AND (value_min IS NOT NULL OR min_inclusive = TRUE)
        AND (value_max IS NOT NULL OR max_inclusive = TRUE)
    ),
    CONSTRAINT ic_staging_needs_stage CHECK (indicator_purpose <> 'staging' OR disease_stage_id IS NOT NULL),
    CONSTRAINT ic_state_implies_female CHECK (physiological_state IS NULL OR sex IS NULL OR sex = 'female'),
    CONSTRAINT ic_age_order CHECK (age_max_months IS NULL OR age_min_months IS NULL OR age_max_months >= age_min_months)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_indicator_criteria_condition
    ON indicator_criteria(health_condition_id, disease_stage_id, review_status);
CREATE INDEX ix_indicator_criteria_stage_fk
    ON indicator_criteria(disease_stage_id, health_condition_id);
CREATE INDEX ix_indicator_criteria_indicator
    ON indicator_criteria(health_indicator_id, value_kind, indicator_purpose);

CREATE TABLE IF NOT EXISTS plan_applied_criteria (
    plan_applied_criterion_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nutrition_plan_id BIGINT NOT NULL,
    FOREIGN KEY (nutrition_plan_id) REFERENCES nutrition_plans(nutrition_plan_id) ON DELETE CASCADE,
    nutrient_criterion_id BIGINT,
    FOREIGN KEY (nutrient_criterion_id) REFERENCES nutrient_criteria(nutrient_criterion_id),
    indicator_criterion_id BIGINT,
    FOREIGN KEY (indicator_criterion_id) REFERENCES indicator_criteria(indicator_criterion_id),
        notes             TEXT,
    UNIQUE (nutrition_plan_id, nutrient_criterion_id),
    UNIQUE (nutrition_plan_id, indicator_criterion_id),
    CONSTRAINT pac_exactly_one_criterion CHECK (
        (nutrient_criterion_id IS NOT NULL AND indicator_criterion_id IS NULL)
        OR (nutrient_criterion_id IS NULL AND indicator_criterion_id IS NOT NULL)
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE INDEX ix_plan_applied_nutrient ON plan_applied_criteria(nutrient_criterion_id);
CREATE INDEX ix_plan_applied_indicator ON plan_applied_criteria(indicator_criterion_id);
