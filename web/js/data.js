// 자동 생성 파일 (tools/build_web.ps1) - 직접 고치지 말고 data/*.json 을 고치세요.
var GD_DATA = {
"buildings": {
  "schema_version": 1,
  "balance_status": "prototype",
  "tile_size_px": 32,
  "buildings": [
    {
      "building_id": "bakery",
      "name_ko": "빵집",
      "zone_id": "village",
      "category": "shop",
      "phase": "A",
      "footprint_tiles": {
        "width": 6,
        "height": 5
      },
      "build_cost_gold": 0,
      "upgrade_base_cost_gold": 300,
      "starting_building": true,
      "optional": false,
      "max_level": 3,
      "unlock": {
        "all_of": []
      },
      "inventory": {
        "input_capacity": 30,
        "output_capacity": 30,
        "shared_capacity": 0,
        "input_item_limits": {},
        "starting_input": {
          "flour": 12
        }
      },
      "visual": {
        "sprite_prefix": "bakery",
        "sprite_size_px": {
          "width": 192,
          "height": 192
        },
        "pivot_px": {
          "x": 96,
          "y": 177
        },
        "levels": [
          {
            "level": 1,
            "sprite_path": "res://assets/buildings/bakery_lv01.png"
          },
          {
            "level": 2,
            "sprite_path": "res://assets/buildings/bakery_lv02.png"
          },
          {
            "level": 3,
            "sprite_path": "res://assets/buildings/bakery_lv03.png"
          }
        ]
      }
    },
    {
      "building_id": "wheat_farm",
      "name_ko": "밀밭",
      "zone_id": "production",
      "category": "farm",
      "phase": "A",
      "footprint_tiles": {
        "width": 9,
        "height": 8
      },
      "build_cost_gold": 200,
      "upgrade_base_cost_gold": 200,
      "starting_building": false,
      "optional": false,
      "max_level": 3,
      "unlock": {
        "all_of": [
          {
            "type": "item_sold",
            "item_id": "bread",
            "building_id": "bakery",
            "count": 1
          }
        ]
      },
      "inventory": {
        "input_capacity": 0,
        "output_capacity": 60,
        "shared_capacity": 0,
        "input_item_limits": {},
        "starting_input": {}
      },
      "visual": {
        "sprite_prefix": "wheat_farm",
        "sprite_size_px": {
          "width": 192,
          "height": 192
        },
        "pivot_px": {
          "x": 96,
          "y": 177
        },
        "levels": [
          {
            "level": 1,
            "sprite_path": "res://assets/buildings/wheat_farm_lv01.png"
          },
          {
            "level": 2,
            "sprite_path": "res://assets/buildings/wheat_farm_lv02.png"
          },
          {
            "level": 3,
            "sprite_path": "res://assets/buildings/wheat_farm_lv03.png"
          }
        ]
      }
    },
    {
      "building_id": "flour_mill",
      "name_ko": "제분소",
      "zone_id": "production",
      "category": "processor",
      "phase": "A",
      "footprint_tiles": {
        "width": 8,
        "height": 8
      },
      "build_cost_gold": 300,
      "upgrade_base_cost_gold": 300,
      "starting_building": false,
      "optional": false,
      "max_level": 3,
      "unlock": {
        "all_of": [
          {
            "type": "item_produced",
            "item_id": "wheat",
            "building_id": "wheat_farm",
            "count": 1
          }
        ]
      },
      "inventory": {
        "input_capacity": 30,
        "output_capacity": 60,
        "shared_capacity": 0,
        "input_item_limits": {},
        "starting_input": {}
      },
      "visual": {
        "sprite_prefix": "flour_mill",
        "sprite_size_px": {
          "width": 192,
          "height": 192
        },
        "pivot_px": {
          "x": 96,
          "y": 177
        },
        "levels": [
          {
            "level": 1,
            "sprite_path": "res://assets/buildings/flour_mill_lv01.png"
          },
          {
            "level": 2,
            "sprite_path": "res://assets/buildings/flour_mill_lv02.png"
          },
          {
            "level": 3,
            "sprite_path": "res://assets/buildings/flour_mill_lv03.png"
          }
        ]
      }
    },
    {
      "building_id": "warehouse",
      "name_ko": "창고",
      "zone_id": "production",
      "category": "storage",
      "phase": "A",
      "footprint_tiles": {
        "width": 7,
        "height": 5
      },
      "build_cost_gold": 400,
      "upgrade_base_cost_gold": 400,
      "starting_building": false,
      "optional": true,
      "max_level": 3,
      "unlock": {
        "all_of": [
          {
            "type": "building_constructed",
            "building_id": "flour_mill"
          }
        ]
      },
      "inventory": {
        "input_capacity": 0,
        "output_capacity": 0,
        "shared_capacity": 120,
        "input_item_limits": {},
        "starting_input": {}
      },
      "visual": {
        "sprite_prefix": "warehouse",
        "sprite_size_px": null,
        "pivot_px": null,
        "levels": [
          {
            "level": 1,
            "sprite_path": null
          },
          {
            "level": 2,
            "sprite_path": null
          },
          {
            "level": 3,
            "sprite_path": null
          }
        ]
      }
    },
    {
      "building_id": "coffee_farm",
      "name_ko": "커피농장",
      "zone_id": "production",
      "category": "farm",
      "phase": "B",
      "footprint_tiles": {
        "width": 9,
        "height": 7
      },
      "build_cost_gold": 800,
      "upgrade_base_cost_gold": 800,
      "starting_building": false,
      "optional": false,
      "max_level": 3,
      "unlock": {
        "all_of": [
          {
            "type": "item_sold",
            "item_id": "bread",
            "building_id": "bakery",
            "count": 40
          }
        ]
      },
      "inventory": {
        "input_capacity": 0,
        "output_capacity": 60,
        "shared_capacity": 0,
        "input_item_limits": {},
        "starting_input": {}
      },
      "visual": {
        "sprite_prefix": "coffee_farm",
        "sprite_size_px": null,
        "pivot_px": null,
        "levels": [
          {
            "level": 1,
            "sprite_path": null
          },
          {
            "level": 2,
            "sprite_path": null
          },
          {
            "level": 3,
            "sprite_path": null
          }
        ]
      }
    },
    {
      "building_id": "coffee_roastery",
      "name_ko": "로스팅 시설",
      "zone_id": "production",
      "category": "processor",
      "phase": "B",
      "footprint_tiles": {
        "width": 7,
        "height": 5
      },
      "build_cost_gold": 1000,
      "upgrade_base_cost_gold": 1000,
      "starting_building": false,
      "optional": false,
      "max_level": 3,
      "unlock": {
        "all_of": [
          {
            "type": "item_produced",
            "item_id": "coffee_cherry",
            "building_id": "coffee_farm",
            "count": 1
          }
        ]
      },
      "inventory": {
        "input_capacity": 30,
        "output_capacity": 60,
        "shared_capacity": 0,
        "input_item_limits": {},
        "starting_input": {}
      },
      "visual": {
        "sprite_prefix": "coffee_roastery",
        "sprite_size_px": null,
        "pivot_px": null,
        "levels": [
          {
            "level": 1,
            "sprite_path": null
          },
          {
            "level": 2,
            "sprite_path": null
          },
          {
            "level": 3,
            "sprite_path": null
          }
        ]
      }
    },
    {
      "building_id": "cafe",
      "name_ko": "카페",
      "zone_id": "village",
      "category": "shop",
      "phase": "B",
      "footprint_tiles": {
        "width": 6,
        "height": 5
      },
      "build_cost_gold": 1200,
      "upgrade_base_cost_gold": 1200,
      "starting_building": false,
      "optional": false,
      "max_level": 3,
      "unlock": {
        "all_of": [
          {
            "type": "item_produced",
            "item_id": "coffee_beans",
            "building_id": "coffee_roastery",
            "count": 1
          }
        ]
      },
      "inventory": {
        "input_capacity": 60,
        "output_capacity": 40,
        "shared_capacity": 0,
        "input_item_limits": {
          "coffee_beans": 40,
          "milk": 20
        },
        "starting_input": {}
      },
      "visual": {
        "sprite_prefix": "cafe",
        "sprite_size_px": null,
        "pivot_px": null,
        "levels": [
          {
            "level": 1,
            "sprite_path": null
          },
          {
            "level": 2,
            "sprite_path": null
          },
          {
            "level": 3,
            "sprite_path": null
          }
        ]
      }
    },
    {
      "building_id": "ranch",
      "name_ko": "목장",
      "zone_id": "production",
      "category": "farm",
      "phase": "B",
      "footprint_tiles": {
        "width": 8,
        "height": 5
      },
      "build_cost_gold": 1500,
      "upgrade_base_cost_gold": 1500,
      "starting_building": false,
      "optional": false,
      "max_level": 3,
      "unlock": {
        "all_of": [
          {
            "type": "shop_items_sold",
            "building_id": "cafe",
            "count": 20
          }
        ]
      },
      "inventory": {
        "input_capacity": 0,
        "output_capacity": 60,
        "shared_capacity": 0,
        "input_item_limits": {},
        "starting_input": {}
      },
      "visual": {
        "sprite_prefix": "ranch",
        "sprite_size_px": null,
        "pivot_px": null,
        "levels": [
          {
            "level": 1,
            "sprite_path": null
          },
          {
            "level": 2,
            "sprite_path": null
          },
          {
            "level": 3,
            "sprite_path": null
          }
        ]
      }
    },
    {
      "building_id": "flower_farm",
      "name_ko": "꽃밭",
      "zone_id": "production",
      "category": "farm",
      "phase": "C",
      "footprint_tiles": {
        "width": 9,
        "height": 5
      },
      "build_cost_gold": 1800,
      "upgrade_base_cost_gold": 1800,
      "starting_building": false,
      "optional": false,
      "max_level": 3,
      "unlock": {
        "all_of": [
          {
            "type": "shop_items_sold",
            "building_id": "cafe",
            "count": 40
          }
        ]
      },
      "inventory": {
        "input_capacity": 0,
        "output_capacity": 60,
        "shared_capacity": 0,
        "input_item_limits": {},
        "starting_input": {}
      },
      "visual": {
        "sprite_prefix": "flower_farm",
        "sprite_size_px": null,
        "pivot_px": null,
        "levels": [
          {
            "level": 1,
            "sprite_path": null
          },
          {
            "level": 2,
            "sprite_path": null
          },
          {
            "level": 3,
            "sprite_path": null
          }
        ]
      }
    },
    {
      "building_id": "flower_shop",
      "name_ko": "꽃집",
      "zone_id": "village",
      "category": "shop",
      "phase": "C",
      "footprint_tiles": {
        "width": 5,
        "height": 4
      },
      "build_cost_gold": 2000,
      "upgrade_base_cost_gold": 2000,
      "starting_building": false,
      "optional": false,
      "max_level": 3,
      "unlock": {
        "all_of": [
          {
            "type": "building_items_produced",
            "building_id": "flower_farm",
            "count": 1
          }
        ]
      },
      "inventory": {
        "input_capacity": 60,
        "output_capacity": 40,
        "shared_capacity": 0,
        "input_item_limits": {
          "tulip": 30,
          "rose": 30
        },
        "starting_input": {}
      },
      "visual": {
        "sprite_prefix": "flower_shop",
        "sprite_size_px": null,
        "pivot_px": null,
        "levels": [
          {
            "level": 1,
            "sprite_path": null
          },
          {
            "level": 2,
            "sprite_path": null
          },
          {
            "level": 3,
            "sprite_path": null
          }
        ]
      }
    },
    {
      "building_id": "house",
      "name_ko": "주민 주택",
      "zone_id": "village",
      "category": "housing",
      "phase": "C",
      "footprint_tiles": {
        "width": 4,
        "height": 4
      },
      "build_cost_gold": 1000,
      "upgrade_base_cost_gold": 1000,
      "starting_building": false,
      "optional": true,
      "max_level": 3,
      "unlock": {
        "all_of": [
          {
            "type": "village_level",
            "level": 2
          }
        ]
      },
      "inventory": {
        "input_capacity": 0,
        "output_capacity": 0,
        "shared_capacity": 0,
        "input_item_limits": {},
        "starting_input": {}
      },
      "visual": {
        "sprite_prefix": "house",
        "sprite_size_px": null,
        "pivot_px": null,
        "levels": [
          {
            "level": 1,
            "sprite_path": null
          },
          {
            "level": 2,
            "sprite_path": null
          },
          {
            "level": 3,
            "sprite_path": null
          }
        ]
      }
    },
    {
      "building_id": "general_store",
      "name_ko": "잡화점",
      "zone_id": "village",
      "category": "shop",
      "phase": "D",
      "footprint_tiles": {
        "width": 6,
        "height": 4
      },
      "build_cost_gold": 3000,
      "upgrade_base_cost_gold": 3000,
      "starting_building": false,
      "optional": false,
      "max_level": 3,
      "unlock": {
        "all_of": [
          {
            "type": "shop_items_sold",
            "building_id": "flower_shop",
            "count": 30
          },
          {
            "type": "building_constructed",
            "building_id": "cafe"
          }
        ]
      },
      "inventory": {
        "input_capacity": 0,
        "output_capacity": 40,
        "shared_capacity": 0,
        "input_item_limits": {},
        "starting_input": {}
      },
      "visual": {
        "sprite_prefix": "general_store",
        "sprite_size_px": null,
        "pivot_px": null,
        "levels": [
          {
            "level": 1,
            "sprite_path": null
          },
          {
            "level": 2,
            "sprite_path": null
          },
          {
            "level": 3,
            "sprite_path": null
          }
        ]
      }
    }
  ]
}
,
"items": {
  "schema_version": 1,
  "balance_status": "prototype",
  "inventory_policy": {
    "expires": false,
    "quantity_type": "integer"
  },
  "items": [
    {
      "item_id": "gold",
      "name_ko": "골드",
      "phase": "A",
      "categories": [
        "currency"
      ],
      "storage": "wallet",
      "icon_path": "res://assets/items/item_gold.png",
      "sale": null
    },
    {
      "item_id": "wheat",
      "name_ko": "밀",
      "phase": "A",
      "categories": [
        "raw_material"
      ],
      "storage": "inventory",
      "icon_path": "res://assets/items/item_wheat.png",
      "sale": null
    },
    {
      "item_id": "flour",
      "name_ko": "밀가루",
      "phase": "A",
      "categories": [
        "processed_material"
      ],
      "storage": "inventory",
      "icon_path": "res://assets/items/item_flour.png",
      "sale": null
    },
    {
      "item_id": "bread",
      "name_ko": "식빵",
      "phase": "A",
      "categories": [
        "product"
      ],
      "storage": "inventory",
      "icon_path": "res://assets/items/item_bread.png",
      "sale": {
        "shop_id": "bakery",
        "unit_price_gold": 10
      }
    },
    {
      "item_id": "coffee_cherry",
      "name_ko": "커피 열매",
      "phase": "B",
      "categories": [
        "raw_material"
      ],
      "storage": "inventory",
      "icon_path": null,
      "sale": null
    },
    {
      "item_id": "coffee_beans",
      "name_ko": "원두",
      "phase": "B",
      "categories": [
        "processed_material"
      ],
      "storage": "inventory",
      "icon_path": null,
      "sale": null
    },
    {
      "item_id": "milk",
      "name_ko": "우유",
      "phase": "B",
      "categories": [
        "raw_material"
      ],
      "storage": "inventory",
      "icon_path": null,
      "sale": null
    },
    {
      "item_id": "egg",
      "name_ko": "달걀",
      "phase": "B",
      "categories": [
        "raw_material"
      ],
      "storage": "inventory",
      "icon_path": null,
      "sale": null
    },
    {
      "item_id": "americano",
      "name_ko": "아메리카노",
      "phase": "B",
      "categories": [
        "product"
      ],
      "storage": "inventory",
      "icon_path": null,
      "sale": {
        "shop_id": "cafe",
        "unit_price_gold": 20
      }
    },
    {
      "item_id": "latte",
      "name_ko": "카페라테",
      "phase": "B",
      "categories": [
        "product"
      ],
      "storage": "inventory",
      "icon_path": null,
      "sale": {
        "shop_id": "cafe",
        "unit_price_gold": 30
      }
    },
    {
      "item_id": "tulip",
      "name_ko": "튤립",
      "phase": "C",
      "categories": [
        "raw_material",
        "product"
      ],
      "storage": "inventory",
      "icon_path": null,
      "sale": {
        "shop_id": "flower_shop",
        "unit_price_gold": 12
      }
    },
    {
      "item_id": "rose",
      "name_ko": "장미",
      "phase": "C",
      "categories": [
        "raw_material",
        "product"
      ],
      "storage": "inventory",
      "icon_path": null,
      "sale": {
        "shop_id": "flower_shop",
        "unit_price_gold": 16
      }
    },
    {
      "item_id": "bouquet",
      "name_ko": "꽃다발",
      "phase": "C",
      "categories": [
        "product"
      ],
      "storage": "inventory",
      "icon_path": null,
      "sale": {
        "shop_id": "flower_shop",
        "unit_price_gold": 40
      }
    },
    {
      "item_id": "wooden_box",
      "name_ko": "나무 상자",
      "phase": "D",
      "categories": [
        "product"
      ],
      "storage": "inventory",
      "icon_path": null,
      "sale": {
        "shop_id": "general_store",
        "unit_price_gold": 8
      }
    }
  ]
}
,
"recipes": {
  "schema_version": 1,
  "balance_status": "prototype",
  "source": "마을이_자라는_시간_생산_및_경제_시스템_설계서_v0.1.md 3.2, 5",
  "notes_ko": [
    "slot=production: 입력 재고를 소비하여 출력 재고 생성",
    "slot=sale: 출력(없으면 입력) 재고의 상품을 소비하여 gold_reward 지급",
    "cost_gold: 작업 시작 시 차감되는 골드(잡화점 도매)",
    "duration_ms는 Lv1 기준이며 레벨 시간 배율을 곱한다"
  ],
  "recipes": [
    { "recipe_id": "grow_wheat", "building_id": "wheat_farm", "slot": "production", "inputs": {}, "outputs": { "wheat": 1 }, "duration_ms": 10000, "cost_gold": 0, "gold_reward": 0 },
    { "recipe_id": "mill_flour", "building_id": "flour_mill", "slot": "production", "inputs": { "wheat": 1 }, "outputs": { "flour": 1 }, "duration_ms": 10000, "cost_gold": 0, "gold_reward": 0 },
    { "recipe_id": "bake_bread", "building_id": "bakery", "slot": "production", "inputs": { "flour": 1 }, "outputs": { "bread": 1 }, "duration_ms": 15000, "cost_gold": 0, "gold_reward": 0 },
    { "recipe_id": "sell_bread", "building_id": "bakery", "slot": "sale", "inputs": { "bread": 1 }, "outputs": {}, "duration_ms": 5000, "cost_gold": 0, "gold_reward": 10 },

    { "recipe_id": "grow_coffee", "building_id": "coffee_farm", "slot": "production", "inputs": {}, "outputs": { "coffee_cherry": 1 }, "duration_ms": 12000, "cost_gold": 0, "gold_reward": 0 },
    { "recipe_id": "roast_coffee", "building_id": "coffee_roastery", "slot": "production", "inputs": { "coffee_cherry": 1 }, "outputs": { "coffee_beans": 1 }, "duration_ms": 12000, "cost_gold": 0, "gold_reward": 0 },
    { "recipe_id": "brew_latte", "building_id": "cafe", "slot": "production", "inputs": { "coffee_beans": 1, "milk": 1 }, "outputs": { "latte": 1 }, "duration_ms": 25000, "cost_gold": 0, "gold_reward": 0 },
    { "recipe_id": "brew_americano", "building_id": "cafe", "slot": "production", "inputs": { "coffee_beans": 1 }, "outputs": { "americano": 1 }, "duration_ms": 20000, "cost_gold": 0, "gold_reward": 0 },
    { "recipe_id": "sell_latte", "building_id": "cafe", "slot": "sale", "inputs": { "latte": 1 }, "outputs": {}, "duration_ms": 5000, "cost_gold": 0, "gold_reward": 30 },
    { "recipe_id": "sell_americano", "building_id": "cafe", "slot": "sale", "inputs": { "americano": 1 }, "outputs": {}, "duration_ms": 5000, "cost_gold": 0, "gold_reward": 20 },
    { "recipe_id": "ranch_milk", "building_id": "ranch", "slot": "production", "inputs": {}, "outputs": { "milk": 1 }, "duration_ms": 20000, "cost_gold": 0, "gold_reward": 0 },
    { "recipe_id": "ranch_egg", "building_id": "ranch", "slot": "production", "inputs": {}, "outputs": { "egg": 1 }, "duration_ms": 30000, "cost_gold": 0, "gold_reward": 0 },

    { "recipe_id": "grow_tulip", "building_id": "flower_farm", "slot": "production", "inputs": {}, "outputs": { "tulip": 1 }, "duration_ms": 15000, "cost_gold": 0, "gold_reward": 0 },
    { "recipe_id": "grow_rose", "building_id": "flower_farm", "slot": "production", "inputs": {}, "outputs": { "rose": 1 }, "duration_ms": 20000, "cost_gold": 0, "gold_reward": 0 },
    { "recipe_id": "make_bouquet", "building_id": "flower_shop", "slot": "production", "inputs": { "tulip": 1, "rose": 1 }, "outputs": { "bouquet": 1 }, "duration_ms": 25000, "cost_gold": 0, "gold_reward": 0 },
    { "recipe_id": "sell_bouquet", "building_id": "flower_shop", "slot": "sale", "inputs": { "bouquet": 1 }, "outputs": {}, "duration_ms": 5000, "cost_gold": 0, "gold_reward": 40 },
    { "recipe_id": "sell_tulip", "building_id": "flower_shop", "slot": "sale", "inputs": { "tulip": 1 }, "outputs": {}, "duration_ms": 5000, "cost_gold": 0, "gold_reward": 12 },
    { "recipe_id": "sell_rose", "building_id": "flower_shop", "slot": "sale", "inputs": { "rose": 1 }, "outputs": {}, "duration_ms": 5000, "cost_gold": 0, "gold_reward": 16 },

    { "recipe_id": "wholesale_wooden_box", "building_id": "general_store", "slot": "production", "inputs": {}, "outputs": { "wooden_box": 1 }, "duration_ms": 15000, "cost_gold": 3, "gold_reward": 0 },
    { "recipe_id": "sell_wooden_box", "building_id": "general_store", "slot": "sale", "inputs": { "wooden_box": 1 }, "outputs": {}, "duration_ms": 5000, "cost_gold": 0, "gold_reward": 8 }
  ]
}
,
"logistics": {
  "schema_version": 1,
  "balance_status": "prototype",
  "policy": {
    "mode": "instant",
    "notes_ko": [
      "초기에는 이동 시간 없이 논리적으로 즉시 이전한다.",
      "이전량 = min(출발 시설 출력 재고, 도착 시설 입력 여유, 목표 비축량 - 현재 입력 재고)",
      "target_stock은 Lv1 기준이며 도착 시설의 저장 용량 배율을 곱한다.",
      "routes 배열 순서가 우선순위다."
    ]
  },
  "routes": [
    { "route_id": "wheat_to_mill", "item_id": "wheat", "source_building_id": "wheat_farm", "target_building_id": "flour_mill", "target_stock": 30 },
    { "route_id": "flour_to_bakery", "item_id": "flour", "source_building_id": "flour_mill", "target_building_id": "bakery", "target_stock": 30 },
    { "route_id": "cherry_to_roastery", "item_id": "coffee_cherry", "source_building_id": "coffee_farm", "target_building_id": "coffee_roastery", "target_stock": 30 },
    { "route_id": "beans_to_cafe", "item_id": "coffee_beans", "source_building_id": "coffee_roastery", "target_building_id": "cafe", "target_stock": 40 },
    { "route_id": "milk_to_cafe", "item_id": "milk", "source_building_id": "ranch", "target_building_id": "cafe", "target_stock": 20 },
    { "route_id": "tulip_to_flower_shop", "item_id": "tulip", "source_building_id": "flower_farm", "target_building_id": "flower_shop", "target_stock": 30 },
    { "route_id": "rose_to_flower_shop", "item_id": "rose", "source_building_id": "flower_farm", "target_building_id": "flower_shop", "target_stock": 30 }
  ]
}
,
"economy": {
  "schema_version": 1,
  "balance_status": "prototype",
  "source": "마을이_자라는_시간_생산_및_경제_시스템_설계서_v0.1.md 3.1, 7.2, 8.1",
  "starting_gold": 1000,
  "offline": {
    "max_elapsed_sec": 43200
  },
  "autosave_interval_sec": 30,
  "level_effects": [
    { "level": 1, "time_multiplier": 1.0, "storage_multiplier": 1.0 },
    { "level": 2, "time_multiplier": 0.8, "storage_multiplier": 1.5 },
    { "level": 3, "time_multiplier": 0.65, "storage_multiplier": 2.0 }
  ],
  "upgrade_cost_multipliers": [1.0, 2.0],
  "village_level": {
    "current_default": 1,
    "status": "undecided",
    "notes_ko": "마을 레벨 조건은 village_levels.json 확정 전까지 1로 고정한다."
  }
}
,
"zones": {
  "schema_version": 1,
  "status": "proposed",
  "source": "마을이_자라는_시간_마을_및_생산_구역_설계서_v0.1.md 2~4, 초기 마을 배경(map_village_stage1.png) 기준으로 재배치",
  "tile_size_px": 32,
  "zones": [
    {
      "zone_id": "village", "name_ko": "마을", "width_tiles": 52, "height_tiles": 29,
      "scene_path": "res://scenes/world/village/village.tscn", "initial_camera_tile": [26, 13],
      "background": { "path": "res://assets/map/map_village_stage1.png", "scale": 1.0 }
    },
    {
      "zone_id": "production", "name_ko": "새 터", "width_tiles": 32, "height_tiles": 32,
      "scene_path": "res://scenes/world/production/production.tscn", "initial_camera_tile": [15, 14]
    }
  ],
  "terrain_notes_ko": "rect = [x, y, w, h] 타일 단위. background가 있는 구역은 길·물이 그림에 그려져 있으므로 roads는 화면에 그리지 않고 배치 검사·이동 경로용으로만 쓴다(그림 속 길 위치와 맞춤). background가 없는 구역은 road_style(stone/dirt)로 코드가 길을 그린다. '새 터'는 초기 마을 지도에 자리가 없는 후반 시설 4곳의 임시 구역이며, 지도 확장(stage2) 때 마을로 옮긴다.",
  "terrain": {
    "village": {
      "road_style": "dirt",
      "roads": [
        [6, 10, 13, 2], [6, 10, 1, 7], [19, 8, 1, 5], [19, 13, 16, 3],
        [35, 6, 2, 11], [35, 9, 15, 1], [50, 9, 1, 8],
        [0, 16, 33, 2], [33, 16, 18, 1],
        [18, 16, 2, 9], [31, 16, 2, 9], [7, 24, 42, 1]
      ],
      "water": []
    },
    "production": {
      "road_style": "dirt",
      "roads": [[15, 0, 2, 32], [1, 15, 30, 2], [7, 14, 1, 1], [16, 6, 12, 1], [6, 24, 21, 1]],
      "water": []
    }
  },
  "plots": [
    { "plot_id": "v_bakery", "zone_id": "village", "allowed_building_id": "bakery", "tile_origin": [20, 7], "footprint_tiles": [7, 6], "interaction_tiles": [[23, 13]] },
    { "plot_id": "v_house_a", "zone_id": "village", "allowed_building_id": "house", "tile_origin": [28, 7], "footprint_tiles": [6, 6], "interaction_tiles": [[30, 13]] },
    { "plot_id": "p_wheat", "zone_id": "village", "allowed_building_id": "wheat_farm", "tile_origin": [7, 4], "footprint_tiles": [12, 6], "interaction_tiles": [[12, 10]] },
    { "plot_id": "p_mill", "zone_id": "village", "allowed_building_id": "flour_mill", "tile_origin": [7, 12], "footprint_tiles": [10, 4], "interaction_tiles": [[11, 16]] },
    { "plot_id": "p_warehouse", "zone_id": "village", "allowed_building_id": "warehouse", "tile_origin": [7, 18], "footprint_tiles": [11, 6], "interaction_tiles": [[12, 17]] },
    { "plot_id": "p_roastery", "zone_id": "village", "allowed_building_id": "coffee_roastery", "tile_origin": [20, 18], "footprint_tiles": [11, 6], "interaction_tiles": [[25, 17]] },
    { "plot_id": "p_coffee_farm", "zone_id": "village", "allowed_building_id": "coffee_farm", "tile_origin": [33, 17], "footprint_tiles": [14, 7], "interaction_tiles": [[39, 16]] },
    { "plot_id": "p_ranch", "zone_id": "village", "allowed_building_id": "ranch", "tile_origin": [37, 10], "footprint_tiles": [12, 5], "interaction_tiles": [[36, 12]] },
    { "plot_id": "v_cafe", "zone_id": "village", "allowed_building_id": "cafe", "tile_origin": [37, 4], "footprint_tiles": [9, 4], "interaction_tiles": [[40, 9]] },
    { "plot_id": "v_flower_shop", "zone_id": "production", "allowed_building_id": "flower_shop", "tile_origin": [3, 9], "footprint_tiles": [5, 4], "interaction_tiles": [[5, 14]] },
    { "plot_id": "v_general_store", "zone_id": "production", "allowed_building_id": "general_store", "tile_origin": [20, 17], "footprint_tiles": [6, 4], "interaction_tiles": [[23, 16]] },
    { "plot_id": "v_house_b", "zone_id": "production", "allowed_building_id": "house", "tile_origin": [20, 7], "footprint_tiles": [4, 4], "interaction_tiles": [[21, 6]] },
    { "plot_id": "p_flower_farm", "zone_id": "production", "allowed_building_id": "flower_farm", "tile_origin": [3, 25], "footprint_tiles": [9, 5], "interaction_tiles": [[7, 24]] }
  ]
}
,
"characters": {
  "schema_version": 1,
  "data_version": "0.1.0",
  "default_character_id": "protagonist",
  "character_selection": {
    "enabled": false,
    "available_character_ids": [
      "protagonist"
    ]
  },
  "name_rules": {
    "required": true,
    "default_value": "",
    "min_length": 1,
    "max_length": 12,
    "length_unit": "unicode_code_points",
    "trim_outer_whitespace": true,
    "allow_internal_space": true,
    "allow_consecutive_spaces": false,
    "allow_unicode_letters": true,
    "allow_combining_marks": true,
    "allow_digits": true,
    "allow_emoji": false,
    "allow_control_characters": false,
    "allowed_pattern": "\\A[\\p{L}\\p{N}][\\p{L}\\p{M}\\p{N}]*(?: [\\p{L}\\p{N}][\\p{L}\\p{M}\\p{N}]*)*\\z",
    "unique_name_required": false,
    "rename_policy": "undecided",
    "prompt_ko": "주인공의 이름을 입력해 주세요.",
    "placeholder_ko": "이름 (1~12자)",
    "error_messages_ko": {
      "required": "이름을 입력해 주세요.",
      "too_short": "이름은 1자 이상 입력해 주세요.",
      "too_long": "이름은 12자 이내로 입력해 주세요.",
      "invalid_characters": "이름에는 문자, 숫자와 한 칸의 공백만 사용할 수 있어요."
    },
    "save_field": "player.name",
    "status": "proposed"
  },
  "characters": [
    {
      "id": "protagonist",
      "role": "player",
      "display_name_ko": "주인공",
      "name_source": "user_input",
      "species": {
        "id": "cat",
        "name_ko": "고양이",
        "anthropomorphic": true,
        "bipedal": true
      },
      "appearance": {
        "id": "cat_cream_olive_01",
        "concept_number": 1,
        "gender_expression": "neutral",
        "body_style": "chibi",
        "head_to_body_proportion": 2.5,
        "fur": {
          "base_color": "cream",
          "pattern": "tabby",
          "marking_color": "light_beige"
        },
        "clothing": {
          "apron_color": "olive_green",
          "style": "bakery_workwear"
        },
        "defining_features_ko": [
          "크림색 털과 은은한 태비 무늬",
          "둥근 얼굴과 삼각형 귀",
          "꼬리",
          "올리브색 앞치마"
        ],
        "art_style": "warm_pixel_art",
        "view": "top_down_quarter"
      },
      "occupation": {
        "id": "bakery_owner",
        "name_ko": "빵집 주인",
        "responsibilities_ko": [
          "빵집 운영",
          "마을 성장 및 시설 관리"
        ],
        "workplace_building_id": "bakery"
      },
      "initial_location": {
        "zone_id": "village",
        "building_id": "bakery",
        "spawn_tile": null
      },
      "movement": {
        "control_mode": null,
        "allowed_directions": [
          "down",
          "left",
          "right",
          "up"
        ],
        "initial_direction": "down",
        "uses_navigation": null
      },
      "sprites": {
        "frame_width_px": 32,
        "frame_height_px": 32,
        "idle": {
          "path": "res://assets/characters/protagonist.png",
          "asset_status": "saved_not_engine_verified",
          "sheet_width_px": 64,
          "sheet_height_px": 64,
          "columns": 2,
          "rows": 2,
          "frames_per_direction": 1,
          "direction_cells": { "down": [0, 0], "right": [1, 0], "up": [0, 1], "left": [1, 1] },
          "mapping_status": "requires_visual_check"
        },
        "walk": {
          "path": "res://assets/characters/protagonist_walk.png",
          "asset_status": "planned",
          "frames_per_direction": null
        },
        "work": {
          "path": "res://assets/characters/protagonist_work.png",
          "asset_status": "planned",
          "frames_per_direction": null
        }
      },
      "portrait": {
        "path": "res://assets/characters/protagonist_portrait.png",
        "source_filename": "올리브 앞치마의 크림 태비 고양이(1).png",
        "asset_status": "source_saved_requires_import"
      },
      "appearance_selection_enabled": false
    }
  ],
  "save_defaults": {
    "player": {
      "character_id": "protagonist",
      "name": ""
    }
  },
  "validation_notes": {
    "name_validation_order": [
      "trim_outer_whitespace",
      "check_required",
      "check_length",
      "check_allowed_pattern"
    ],
    "name_rules_ko": "문자·결합 문자·숫자 및 단일 내부 공백 허용. 길이 검증은 앞뒤 공백 제거 후 유니코드 코드 포인트 기준으로 수행한다. 제어문자·줄바꿈·이모지·특수기호 제외. 동일 이름 허용.",
    "display_name_usage_ko": "게임 내 대화와 UI에는 저장된 player.name을 일반 텍스트로 표시한다. display_name_ko는 개발용 기본 설명이다.",
    "pending_ko": [
      "이름 길이 및 허용 문자 정책은 초기 제안",
      "직접 조작 또는 자동 생활 방식 미정",
      "4방향 시트의 실제 셀 배열 검수 필요",
      "걷기·작업 모션은 제작 및 적용 확인 필요",
      "초상화는 기존 원본을 제안 경로로 정리 후 사용"
    ]
  }
}
,
"residents": {
  "schema_version": 1,
  "data_version": "0.1.0",
  "default_species_style": {
    "anthropomorphic": true,
    "bipedal": true,
    "wears_clothes": true,
    "view": "top_down_quarter",
    "frame_width_px": 32,
    "frame_height_px": 32
  },
  "initial_resident_ids": [
    "npc_baker"
  ],
  "confirmed_resident_ids": [
    "npc_farmer",
    "npc_miller",
    "npc_baker"
  ],
  "residents": [
    {
      "id": "npc_farmer",
      "role": "npc",
      "resident_type": "worker",
      "name": {
        "ko": "황보리",
        "en": "Bori",
        "name_source": "fixed"
      },
      "species": {
        "id": "ox",
        "name_ko": "황소",
        "anthropomorphic": true,
        "bipedal": true
      },
      "occupation": {
        "id": "farmer",
        "name_ko": "농부",
        "responsibilities_ko": [
          "밀 재배 및 수확",
          "밀밭 생산 자동화 안내",
          "제분소 밀 공급 안내",
          "농장 업그레이드 안내"
        ],
        "workplace_building_id": "wheat_farm"
      },
      "appearance": {
        "gender_expression": null,
        "fur": {
          "base_color": "yellow_brown",
          "muzzle_color": "cream"
        },
        "body_shape_ko": "통통하고 듬직함",
        "clothing_ko": [
          "밀짚모자",
          "아이보리 셔츠",
          "청색 멜빵 작업복"
        ],
        "defining_features_ko": [
          "작은 뿔",
          "둥근 코",
          "푸근한 미소"
        ],
        "signature_color": "blue",
        "body_style": "chibi",
        "head_to_body_proportion": 2.5,
        "art_style": "warm_pixel_art",
        "view": "top_down_quarter"
      },
      "personality_ko": [
        "성실함",
        "느긋함",
        "따뜻함"
      ],
      "hobbies_ko": [
        "작물 돌보기",
        "햇볕 쬐기"
      ],
      "background_ko": "오랫동안 마을 농장을 지켜온 농부. 마을이 쇠퇴한 뒤에도 밀밭을 돌보며 다시 활기를 되찾을 날을 기다렸다.",
      "relationships": [
        {
          "resident_id": "npc_miller",
          "type": "old_friend"
        }
      ],
      "initial_location": {
        "zone_id": "production",
        "building_id": "wheat_farm",
        "spawn_tile": null
      },
      "availability": {
        "development_stage": "A",
        "configuration_status": "confirmed",
        "enabled": true,
        "initially_present": false,
        "spawn_condition": {
          "type": "building_operational",
          "building_id": "wheat_farm"
        },
        "count_toward_population": true
      },
      "behavior": {
        "control_mode": "ai",
        "allowed_directions": [
          "down",
          "left",
          "right",
          "up"
        ],
        "initial_direction": "down",
        "uses_navigation": true,
        "visual_only_production_animation": true,
        "work_actions": [
          "sow",
          "harvest"
        ],
        "tutorial_role": true
      },
      "sprites": {
        "frame_width_px": 32,
        "frame_height_px": 32,
        "idle": {
          "path": "res://assets/characters/npc_farmer.png",
          "asset_status": "saved_not_engine_verified",
          "sheet_width_px": null,
          "sheet_height_px": null,
          "columns": null,
          "rows": null,
          "frames_per_direction": null,
          "direction_cells": { "down": [0, 0], "right": [1, 0], "up": [0, 1], "left": [1, 1] },
          "mapping_status": "requires_visual_check"
        },
        "walk": {
          "path": "res://assets/characters/npc_farmer_walk.png",
          "asset_status": "planned",
          "frames_per_direction": null
        },
        "work": [
          {
            "action": "sow",
            "path": "res://assets/characters/npc_farmer_work_sow.png",
            "asset_status": "planned",
            "frames_per_direction": null
          },
          {
            "action": "harvest",
            "path": "res://assets/characters/npc_farmer_work_harvest.png",
            "asset_status": "planned",
            "frames_per_direction": null
          }
        ]
      },
      "portrait": {
        "path": "res://assets/characters/npc_farmer_portrait.png",
        "asset_status": "planned"
      },
      "dialogue": {
        "dialogue_group_id": "dialogue_npc_farmer",
        "sample_lines_ko": [
          "서두르지 않아도 괜찮아. 밀은 제때 자라니까.",
          "오늘은 햇살이 좋아서 밀이 잘 자라겠구먼.",
          "좋은 빵은 좋은 밀에서 시작되는 법이지."
        ]
      }
    },
    {
      "id": "npc_miller",
      "role": "npc",
      "resident_type": "worker",
      "name": {
        "ko": "곰두리",
        "en": "Duri",
        "name_source": "fixed"
      },
      "species": {
        "id": "brown_bear",
        "name_ko": "갈색 곰",
        "anthropomorphic": true,
        "bipedal": true
      },
      "occupation": {
        "id": "miller",
        "name_ko": "제분소 직원",
        "responsibilities_ko": [
          "밀을 밀가루로 가공",
          "제분소 생산 자동화 안내",
          "빵집 밀가루 공급 안내",
          "제분소 업그레이드 안내"
        ],
        "workplace_building_id": "flour_mill"
      },
      "appearance": {
        "gender_expression": null,
        "fur": {
          "base_color": "chestnut_brown",
          "muzzle_color": "light_beige"
        },
        "body_shape_ko": "둥글고 통통함",
        "clothing_ko": [
          "베이지색 셔츠",
          "짙은 갈색 앞치마"
        ],
        "defining_features_ko": [
          "둥근 귀",
          "굵은 눈썹",
          "밀가루가 묻은 앞치마"
        ],
        "signature_color": "brown",
        "body_style": "chibi",
        "head_to_body_proportion": 2.5,
        "art_style": "warm_pixel_art",
        "view": "top_down_quarter"
      },
      "personality_ko": [
        "순박함",
        "듬직함",
        "책임감"
      ],
      "hobbies_ko": [
        "물레방아 관리",
        "장비 수리"
      ],
      "background_ko": "황보리의 오랜 친구. 마을의 오래된 물레방아 제분소를 관리하며 주인공의 빵집이 문을 열자 제분소를 다시 운영한다.",
      "relationships": [
        {
          "resident_id": "npc_farmer",
          "type": "old_friend"
        }
      ],
      "initial_location": {
        "zone_id": "production",
        "building_id": "flour_mill",
        "spawn_tile": null
      },
      "availability": {
        "development_stage": "A",
        "configuration_status": "confirmed",
        "enabled": true,
        "initially_present": false,
        "spawn_condition": {
          "type": "building_operational",
          "building_id": "flour_mill"
        },
        "count_toward_population": true
      },
      "behavior": {
        "control_mode": "ai",
        "allowed_directions": [
          "down",
          "left",
          "right",
          "up"
        ],
        "initial_direction": "down",
        "uses_navigation": true,
        "visual_only_production_animation": true,
        "work_actions": [
          "carry_wheat",
          "mill"
        ],
        "tutorial_role": true
      },
      "sprites": {
        "frame_width_px": 32,
        "frame_height_px": 32,
        "idle": {
          "path": "res://assets/characters/npc_miller.png",
          "asset_status": "saved_not_engine_verified",
          "sheet_width_px": null,
          "sheet_height_px": null,
          "columns": null,
          "rows": null,
          "frames_per_direction": null,
          "direction_cells": { "down": [0, 0], "right": [1, 0], "up": [0, 1], "left": [1, 1] },
          "mapping_status": "requires_visual_check"
        },
        "walk": {
          "path": "res://assets/characters/npc_miller_walk.png",
          "asset_status": "planned",
          "frames_per_direction": null
        },
        "work": [
          {
            "action": "carry_wheat",
            "path": "res://assets/characters/npc_miller_work_carry.png",
            "asset_status": "planned",
            "frames_per_direction": null
          },
          {
            "action": "mill",
            "path": "res://assets/characters/npc_miller_work_mill.png",
            "asset_status": "planned",
            "frames_per_direction": null
          }
        ]
      },
      "portrait": {
        "path": "res://assets/characters/npc_miller_portrait.png",
        "asset_status": "planned"
      },
      "dialogue": {
        "dialogue_group_id": "dialogue_npc_miller",
        "sample_lines_ko": [
          "보리가 보내준 밀이군. 좋은 밀가루로 만들어 줄게.",
          "물레방아 소리를 듣고 있으면 마음이 편해져.",
          "걱정하지 마. 빵집에 필요한 밀가루는 내가 책임질게."
        ]
      }
    },
    {
      "id": "npc_baker",
      "role": "npc",
      "resident_type": "worker",
      "name": {
        "ko": "토담",
        "en": "Todam",
        "name_source": "fixed"
      },
      "species": {
        "id": "rabbit",
        "name_ko": "크림빛 흰색 토끼",
        "anthropomorphic": true,
        "bipedal": true
      },
      "occupation": {
        "id": "baker",
        "name_ko": "빵집 직원",
        "responsibilities_ko": [
          "반죽 및 빵 굽기",
          "빵 진열 및 판매",
          "빵집 자동 생산 안내",
          "초기 빵집 운영 튜토리얼"
        ],
        "workplace_building_id": "bakery"
      },
      "appearance": {
        "gender_expression": "neutral",
        "fur": {
          "base_color": "cream_white"
        },
        "body_shape_ko": "귀엽고 아담함",
        "clothing_ko": [
          "아이보리 셔츠",
          "연분홍색 앞치마",
          "작은 제빵 모자"
        ],
        "defining_features_ko": [
          "긴 귀",
          "분홍빛 볼",
          "밝은 미소"
        ],
        "signature_color": "light_pink",
        "body_style": "chibi",
        "head_to_body_proportion": 2.5,
        "art_style": "warm_pixel_art",
        "view": "top_down_quarter"
      },
      "personality_ko": [
        "밝음",
        "부지런함",
        "호기심"
      ],
      "hobbies_ko": [
        "새로운 빵 레시피 만들기"
      ],
      "background_ko": "마을에서 자란 토끼. 주인공이 오래된 빵집을 다시 열자 함께 일하며 빵집 운영과 자동 생산을 안내한다.",
      "relationships": [],
      "initial_location": {
        "zone_id": "village",
        "building_id": "bakery",
        "spawn_tile": null
      },
      "availability": {
        "development_stage": "A",
        "configuration_status": "confirmed",
        "enabled": true,
        "initially_present": true,
        "spawn_condition": {
          "type": "building_operational",
          "building_id": "bakery"
        },
        "count_toward_population": true
      },
      "behavior": {
        "control_mode": "ai",
        "allowed_directions": [
          "down",
          "left",
          "right",
          "up"
        ],
        "initial_direction": "down",
        "uses_navigation": true,
        "visual_only_production_animation": true,
        "work_actions": [
          "knead",
          "display_bread"
        ],
        "tutorial_role": true
      },
      "sprites": {
        "frame_width_px": 32,
        "frame_height_px": 32,
        "idle": {
          "path": "res://assets/characters/npc_baker.png",
          "asset_status": "saved_not_engine_verified",
          "sheet_width_px": null,
          "sheet_height_px": null,
          "columns": null,
          "rows": null,
          "frames_per_direction": null,
          "direction_cells": { "down": [0, 0], "right": [1, 0], "up": [0, 1], "left": [1, 1] },
          "mapping_status": "requires_visual_check"
        },
        "walk": {
          "path": "res://assets/characters/npc_baker_walk.png",
          "asset_status": "planned",
          "frames_per_direction": null
        },
        "work": [
          {
            "action": "knead",
            "path": "res://assets/characters/npc_baker_work_knead.png",
            "asset_status": "planned",
            "frames_per_direction": null
          },
          {
            "action": "display_bread",
            "path": "res://assets/characters/npc_baker_work_display.png",
            "asset_status": "planned",
            "frames_per_direction": null
          }
        ]
      },
      "portrait": {
        "path": "res://assets/characters/npc_baker_portrait.png",
        "asset_status": "planned"
      },
      "dialogue": {
        "dialogue_group_id": "dialogue_npc_baker",
        "sample_lines_ko": [
          "오늘도 따끈따끈한 빵을 만들어 볼까요?",
          "갓 구운 빵 냄새는 언제 맡아도 행복해요!",
          "보리 아저씨가 가져다준 밀이라면 맛있는 빵을 만들 수 있겠어요."
        ]
      },
      "favorites": {
        "food_ko": "당근빵"
      }
    },
    {
      "id": "npc_barista",
      "role": "npc",
      "resident_type": "worker",
      "name": {
        "ko": null,
        "en": null,
        "name_source": "undecided"
      },
      "species": {
        "id": "fox",
        "name_ko": "여우",
        "anthropomorphic": true,
        "bipedal": true
      },
      "occupation": {
        "id": "barista",
        "name_ko": "카페 직원",
        "responsibilities_ko": [
          "음료 제조 및 판매"
        ],
        "workplace_building_id": "cafe"
      },
      "appearance": null,
      "personality_ko": [],
      "hobbies_ko": [],
      "background_ko": null,
      "relationships": [],
      "initial_location": {
        "zone_id": "village",
        "building_id": "cafe",
        "spawn_tile": null
      },
      "availability": {
        "development_stage": "B",
        "configuration_status": "proposed",
        "enabled": false,
        "initially_present": false,
        "spawn_condition": {
          "type": "building_operational",
          "building_id": "cafe"
        },
        "count_toward_population": true
      },
      "behavior": {
        "control_mode": "ai",
        "allowed_directions": [
          "down",
          "left",
          "right",
          "up"
        ],
        "initial_direction": "down",
        "uses_navigation": true,
        "visual_only_production_animation": true,
        "work_actions": [],
        "tutorial_role": false
      },
      "sprites": {
        "frame_width_px": 32,
        "frame_height_px": 32,
        "idle": {
          "path": "res://assets/characters/npc_barista.png",
          "asset_status": "planned",
          "sheet_width_px": null,
          "sheet_height_px": null,
          "columns": null,
          "rows": null,
          "frames_per_direction": null,
          "direction_cells": { "down": [0, 0], "right": [1, 0], "up": [0, 1], "left": [1, 1] },
          "mapping_status": "requires_visual_check"
        },
        "walk": {
          "path": "res://assets/characters/npc_barista_walk.png",
          "asset_status": "planned",
          "frames_per_direction": null
        },
        "work": []
      },
      "portrait": {
        "path": "res://assets/characters/npc_barista_portrait.png",
        "asset_status": "planned"
      },
      "dialogue": {
        "dialogue_group_id": "dialogue_npc_barista",
        "sample_lines_ko": []
      }
    },
    {
      "id": "npc_rancher",
      "role": "npc",
      "resident_type": "worker",
      "name": {
        "ko": null,
        "en": null,
        "name_source": "undecided"
      },
      "species": {
        "id": "dog",
        "name_ko": "강아지",
        "anthropomorphic": true,
        "bipedal": true
      },
      "occupation": {
        "id": "rancher",
        "name_ko": "목장 관리자",
        "responsibilities_ko": [
          "목장 운영"
        ],
        "workplace_building_id": "ranch"
      },
      "appearance": null,
      "personality_ko": [],
      "hobbies_ko": [],
      "background_ko": null,
      "relationships": [],
      "initial_location": {
        "zone_id": "production",
        "building_id": "ranch",
        "spawn_tile": null
      },
      "availability": {
        "development_stage": "B",
        "configuration_status": "proposed",
        "enabled": false,
        "initially_present": false,
        "spawn_condition": {
          "type": "building_operational",
          "building_id": "ranch"
        },
        "count_toward_population": true
      },
      "behavior": {
        "control_mode": "ai",
        "allowed_directions": [
          "down",
          "left",
          "right",
          "up"
        ],
        "initial_direction": "down",
        "uses_navigation": true,
        "visual_only_production_animation": true,
        "work_actions": [],
        "tutorial_role": false
      },
      "sprites": {
        "frame_width_px": 32,
        "frame_height_px": 32,
        "idle": {
          "path": "res://assets/characters/npc_rancher.png",
          "asset_status": "planned",
          "sheet_width_px": null,
          "sheet_height_px": null,
          "columns": null,
          "rows": null,
          "frames_per_direction": null,
          "direction_cells": { "down": [0, 0], "right": [1, 0], "up": [0, 1], "left": [1, 1] },
          "mapping_status": "requires_visual_check"
        },
        "walk": {
          "path": "res://assets/characters/npc_rancher_walk.png",
          "asset_status": "planned",
          "frames_per_direction": null
        },
        "work": []
      },
      "portrait": {
        "path": "res://assets/characters/npc_rancher_portrait.png",
        "asset_status": "planned"
      },
      "dialogue": {
        "dialogue_group_id": "dialogue_npc_rancher",
        "sample_lines_ko": []
      }
    },
    {
      "id": "npc_florist",
      "role": "npc",
      "resident_type": "worker",
      "name": {
        "ko": null,
        "en": null,
        "name_source": "undecided"
      },
      "species": {
        "id": "squirrel",
        "name_ko": "다람쥐",
        "anthropomorphic": true,
        "bipedal": true
      },
      "occupation": {
        "id": "florist",
        "name_ko": "꽃집 직원",
        "responsibilities_ko": [
          "꽃 가공 및 판매"
        ],
        "workplace_building_id": "flower_shop"
      },
      "appearance": null,
      "personality_ko": [],
      "hobbies_ko": [],
      "background_ko": null,
      "relationships": [],
      "initial_location": {
        "zone_id": "village",
        "building_id": "flower_shop",
        "spawn_tile": null
      },
      "availability": {
        "development_stage": "C",
        "configuration_status": "proposed",
        "enabled": false,
        "initially_present": false,
        "spawn_condition": {
          "type": "building_operational",
          "building_id": "flower_shop"
        },
        "count_toward_population": true
      },
      "behavior": {
        "control_mode": "ai",
        "allowed_directions": [
          "down",
          "left",
          "right",
          "up"
        ],
        "initial_direction": "down",
        "uses_navigation": true,
        "visual_only_production_animation": true,
        "work_actions": [],
        "tutorial_role": false
      },
      "sprites": {
        "frame_width_px": 32,
        "frame_height_px": 32,
        "idle": {
          "path": "res://assets/characters/npc_florist.png",
          "asset_status": "planned",
          "sheet_width_px": null,
          "sheet_height_px": null,
          "columns": null,
          "rows": null,
          "frames_per_direction": null,
          "direction_cells": { "down": [0, 0], "right": [1, 0], "up": [0, 1], "left": [1, 1] },
          "mapping_status": "requires_visual_check"
        },
        "walk": {
          "path": "res://assets/characters/npc_florist_walk.png",
          "asset_status": "planned",
          "frames_per_direction": null
        },
        "work": []
      },
      "portrait": {
        "path": "res://assets/characters/npc_florist_portrait.png",
        "asset_status": "planned"
      },
      "dialogue": {
        "dialogue_group_id": "dialogue_npc_florist",
        "sample_lines_ko": []
      }
    },
    {
      "id": "npc_shopkeeper",
      "role": "npc",
      "resident_type": "worker",
      "name": {
        "ko": null,
        "en": null,
        "name_source": "undecided"
      },
      "species": {
        "id": "raccoon_dog",
        "name_ko": "너구리",
        "anthropomorphic": true,
        "bipedal": true
      },
      "occupation": {
        "id": "shopkeeper",
        "name_ko": "잡화점 주인",
        "responsibilities_ko": [
          "생활용품 및 꾸미기 상품 판매"
        ],
        "workplace_building_id": "general_store"
      },
      "appearance": null,
      "personality_ko": [],
      "hobbies_ko": [],
      "background_ko": null,
      "relationships": [],
      "initial_location": {
        "zone_id": "village",
        "building_id": "general_store",
        "spawn_tile": null
      },
      "availability": {
        "development_stage": "D",
        "configuration_status": "proposed",
        "enabled": false,
        "initially_present": false,
        "spawn_condition": {
          "type": "building_operational",
          "building_id": "general_store"
        },
        "count_toward_population": true
      },
      "behavior": {
        "control_mode": "ai",
        "allowed_directions": [
          "down",
          "left",
          "right",
          "up"
        ],
        "initial_direction": "down",
        "uses_navigation": true,
        "visual_only_production_animation": true,
        "work_actions": [],
        "tutorial_role": false
      },
      "sprites": {
        "frame_width_px": 32,
        "frame_height_px": 32,
        "idle": {
          "path": "res://assets/characters/npc_shopkeeper.png",
          "asset_status": "planned",
          "sheet_width_px": null,
          "sheet_height_px": null,
          "columns": null,
          "rows": null,
          "frames_per_direction": null,
          "direction_cells": { "down": [0, 0], "right": [1, 0], "up": [0, 1], "left": [1, 1] },
          "mapping_status": "requires_visual_check"
        },
        "walk": {
          "path": "res://assets/characters/npc_shopkeeper_walk.png",
          "asset_status": "planned",
          "frames_per_direction": null
        },
        "work": []
      },
      "portrait": {
        "path": "res://assets/characters/npc_shopkeeper_portrait.png",
        "asset_status": "planned"
      },
      "dialogue": {
        "dialogue_group_id": "dialogue_npc_shopkeeper",
        "sample_lines_ko": []
      }
    }
  ],
  "resident_templates": [
    {
      "id": "npc_villager_a",
      "resident_type": "villager",
      "name_ko": null,
      "species_id": null,
      "occupation_id": null,
      "zone_id": "village",
      "enabled": false,
      "count_toward_population": true,
      "configuration_status": "proposed"
    },
    {
      "id": "npc_villager_b",
      "resident_type": "villager",
      "name_ko": null,
      "species_id": null,
      "occupation_id": null,
      "zone_id": "village",
      "enabled": false,
      "count_toward_population": true,
      "configuration_status": "proposed"
    },
    {
      "id": "npc_tourist",
      "resident_type": "visitor",
      "name_ko": null,
      "species_id": null,
      "occupation_id": null,
      "zone_id": "village",
      "enabled": false,
      "count_toward_population": false,
      "configuration_status": "future_expansion"
    }
  ],
  "future_npc_candidates": [
    {
      "id": "npc_village_chief",
      "species_id": "turtle",
      "species_name_ko": "거북이",
      "occupation_ko": "마을 이장",
      "enabled": false,
      "name_ko": null,
      "configuration_status": "proposed",
      "development_stage": null
    },
    {
      "id": "npc_mail_carrier",
      "species_id": "sparrow",
      "species_name_ko": "참새",
      "occupation_ko": "우편배달부",
      "enabled": false,
      "name_ko": null,
      "configuration_status": "future_expansion"
    },
    {
      "id": "npc_stationmaster",
      "species_id": "owl",
      "species_name_ko": "부엉이",
      "occupation_ko": "기차역 역장",
      "enabled": false,
      "name_ko": null,
      "configuration_status": "future_expansion"
    }
  ],
  "runtime_rules": {
    "fixed_npc_id": true,
    "unique_id_required": true,
    "player_name_stored_separately": true,
    "spawn_policy": "after_assigned_building_operational",
    "npc_visuals_independent_of_production": true,
    "population_policy": "count_present_residents_once_exclude_visitors",
    "runtime_save_data_separate": true,
    "proposed_settings": [
      "시설 가동 시 등장",
      "주민 수 집계 방식",
      "이동 및 스폰 동작"
    ],
    "notes_ko": [
      "확정 NPC 3종을 우선 구현한다. 시작 시 토담이 있고 황보리와 곰두리는 해당 시설 운영 시 등장하는 방식은 제안이다.",
      "확장 NPC는 종과 직업 후보만 기록하며 이름 및 외형 확정 전 비활성화한다.",
      "시각적 NPC 활동과 실제 생산·재고 처리를 분리한다.",
      "스프라이트 파일 경로는 리소스 제작 목록의 파일명을 기준으로 한다. 셀 배열 및 최종 임포트 검증은 별도로 한다.",
      "NPC별 개별 배정 시설·위치·상태·대화 진행은 런타임 저장 데이터에서 분리 관리한다. 상세 대화는 향후 dialogues.json에서 관리한다."
    ]
  }
}
,
"tutorial": {
  "schema_version": 1,
  "data_version": "0.1.0",
  "notes_ko": "프롤로그와 단계별 튜토리얼 대사. speaker는 residents.json의 id, protagonist, narration 중 하나. {name}은 주인공 이름, {name:은는}/{name:이가}/{name:을를}/{name:과와}/{name:아야}/{name:이에요}는 받침에 맞는 조사를 붙인다. trigger는 buildings.json 해금 조건과 같은 형식(all_of).",
  "prologue": [
    {"speaker": "narration", "text": "바쁜 도시의 하루하루에 지쳐 가던 어느 날, 편지 한 통이 도착했다."},
    {"speaker": "narration", "text": "'조용한 시골 마을의 오래된 빵집을 맡아 줄 분을 찾습니다.'"},
    {"speaker": "narration", "text": "{name:은는} 작은 짐 가방 하나를 들고 마을로 향하는 기차에 올랐다."},
    {"speaker": "npc_baker", "text": "앗, 혹시 새로 오신 빵집 주인님이세요? 기다리고 있었어요!"},
    {"speaker": "protagonist", "text": "안녕하세요, 저는 {name:이에요}. 오늘부터 잘 부탁해요."},
    {"speaker": "npc_baker", "text": "저는 토담이에요! 우리, 이 빵집을 다시 따끈따끈하게 만들어 봐요."}
  ],
  "steps": [
    {
      "id": "todam_welcome",
      "trigger": [],
      "lines": [
        {"speaker": "npc_baker", "text": "창고에 밀가루가 조금 남아 있어요. 식빵은 제가 굽고 진열할게요."},
        {"speaker": "npc_baker", "text": "빵집을 눌러 보면 지금 무엇을 하는지, 재고가 얼마나 있는지 볼 수 있어요."},
        {"speaker": "npc_baker", "text": "첫 식빵이 팔릴 때까지 잠깐만 기다려 볼까요?"}
      ],
      "hint": "빵집을 눌러 보세요 · 첫 식빵 판매 기다리는 중"
    },
    {
      "id": "first_sale",
      "trigger": [{"type": "item_sold", "item_id": "bread", "building_id": "bakery", "count": 1}],
      "lines": [
        {"speaker": "npc_baker", "text": "첫 식빵이 팔렸어요! 위에 골드가 늘어난 거 보이죠?"},
        {"speaker": "npc_baker", "text": "그런데 밀가루는 금방 떨어질 거예요. 생산 구역에 밀밭을 지을 수 있게 됐어요."},
        {"speaker": "npc_baker", "text": "아래 [건설] 메뉴에서 밀밭을 지어 주세요. 황보리 아저씨가 도와줄 거예요."}
      ],
      "hint": "[건설] → 밀밭 짓기"
    },
    {
      "id": "farm_built",
      "trigger": [{"type": "building_constructed", "building_id": "wheat_farm"}],
      "lines": [
        {"speaker": "npc_farmer", "text": "반갑구먼, {name}. 나는 황보리야. 밀은 내가 키워 둘게."},
        {"speaker": "npc_farmer", "text": "서두르지 않아도 괜찮아. 밀은 제때 자라니까."},
        {"speaker": "npc_farmer", "text": "첫 밀이 여물면 곰두리네 제분소도 다시 열 수 있을 거야."}
      ],
      "hint": "첫 밀 수확 기다리는 중"
    },
    {
      "id": "first_wheat",
      "trigger": [{"type": "item_produced", "item_id": "wheat", "building_id": "wheat_farm", "count": 1}],
      "lines": [
        {"speaker": "npc_farmer", "text": "첫 밀이 여물었어! 이제 제분소를 지을 수 있겠구먼."},
        {"speaker": "npc_farmer", "text": "[건설] 메뉴에서 제분소를 지어 줘. 곰두리가 기다리고 있을 거야."}
      ],
      "hint": "[건설] → 제분소 짓기"
    },
    {
      "id": "mill_built",
      "trigger": [{"type": "building_constructed", "building_id": "flour_mill"}],
      "lines": [
        {"speaker": "npc_miller", "text": "보리가 보내준 밀이군. 좋은 밀가루로 만들어 줄게."},
        {"speaker": "npc_miller", "text": "밀은 제분소로, 밀가루는 빵집으로 저절로 옮겨져. 신경 쓰지 않아도 돼."},
        {"speaker": "npc_baker", "text": "이제 밀 → 밀가루 → 식빵이 쉬지 않고 이어져요! 시설을 눌러 업그레이드하면 더 빨라져요."},
        {"speaker": "npc_baker", "text": "앱을 꺼 두어도 마을은 계속 일해요. 다녀오시면 결과를 알려 드릴게요!"}
      ],
      "hint": ""
    }
  ]
}
,
"quest": {
  "schema_version": 1,
  "data_version": "0.1.0",
  "notes_ko": [
    "메인 퀘스트는 선행 퀘스트 완료 순서대로 진행하며 히든 퀘스트는 달성 전까지 목록에서 숨긴다. 모든 퀘스트는 1회만 달성할 수 있다.",
    "보상은 조건을 달성한 퀘스트에 대해 1회만 지급한다. 아이템 보상은 실제 생산·수확량과 별개이다.",
    "wheat_seed, golden_wheat, premium_flour는 items.json에 신규 등록이 필요한 아이템 ID이다.",
    "item_planted, item_harvested 및 recruit_resident는 런타임 연동이 필요한 신규 이벤트/보상 유형이다.",
    "황금 밀 및 우수한 밀가루의 발생 확률은 생산·수확 로직에서 별도로 정의한다. 현재 확률 미정.",
    "황보리와 곰두리의 기존 시설 가동 시 등장 조건은 주민 영입 퀘스트 보상과 연동할 때 변경해야 한다."
  ],
  "quests": [
    {
      "quest_id": "quest_001",
      "name_ko": "밀밭 설치",
      "description_ko": "밀밭 설치하기",
      "category": "main",
      "hidden": false,
      "repeatable": false,
      "prerequisite_quest_ids": [],
      "completion_condition": {
        "all_of": [
          {
            "type": "building_constructed",
            "building_id": "wheat_farm",
            "count": 1
          }
        ]
      },
      "rewards": [
        {
          "type": "item",
          "item_id": "wheat_seed",
          "count": 1
        }
      ]
    },
    {
      "quest_id": "quest_002",
      "name_ko": "밀 심기",
      "description_ko": "설치한 밀밭에 밀 씨앗 심기",
      "category": "main",
      "hidden": false,
      "repeatable": false,
      "prerequisite_quest_ids": [
        "quest_001"
      ],
      "completion_condition": {
        "all_of": [
          {
            "type": "item_planted",
            "building_id": "wheat_farm",
            "item_id": "wheat_seed",
            "count": 1
          }
        ]
      },
      "rewards": [
        {
          "type": "item",
          "item_id": "wheat_seed",
          "count": 10
        }
      ]
    },
    {
      "quest_id": "quest_003",
      "name_ko": "밀 수확하기",
      "description_ko": "다 자란 밀 수확하기",
      "category": "main",
      "hidden": false,
      "repeatable": false,
      "prerequisite_quest_ids": [
        "quest_002"
      ],
      "completion_condition": {
        "all_of": [
          {
            "type": "item_harvested",
            "building_id": "wheat_farm",
            "item_id": "wheat",
            "count": 1
          }
        ]
      },
      "rewards": [
        {
          "type": "item",
          "item_id": "wheat",
          "count": 10
        }
      ]
    },
    {
      "quest_id": "quest_004",
      "name_ko": "제분소 설치하기",
      "description_ko": "제분소 건설",
      "category": "main",
      "hidden": false,
      "repeatable": false,
      "prerequisite_quest_ids": [
        "quest_003"
      ],
      "completion_condition": {
        "all_of": [
          {
            "type": "building_constructed",
            "building_id": "flour_mill",
            "count": 1
          }
        ]
      },
      "rewards": [
        {
          "type": "item",
          "item_id": "flour",
          "count": 10
        }
      ]
    },
    {
      "quest_id": "quest_hidden_001",
      "name_ko": "황금 밀 수확하기",
      "description_ko": "밀 수확 중 일정 확률로 등장하는 황금 밀 수확하기",
      "category": "hidden",
      "hidden": true,
      "repeatable": false,
      "prerequisite_quest_ids": [],
      "completion_condition": {
        "all_of": [
          {
            "type": "item_harvested",
            "building_id": "wheat_farm",
            "item_id": "golden_wheat",
            "count": 1
          }
        ]
      },
      "rewards": [
        {
          "type": "recruit_resident",
          "resident_id": "npc_farmer"
        }
      ]
    },
    {
      "quest_id": "quest_hidden_002",
      "name_ko": "우수한 밀가루 생산하기",
      "description_ko": "제분소에서 우수한 밀가루 생산하기",
      "category": "hidden",
      "hidden": true,
      "repeatable": false,
      "prerequisite_quest_ids": [],
      "completion_condition": {
        "all_of": [
          {
            "type": "item_produced",
            "building_id": "flour_mill",
            "item_id": "premium_flour",
            "count": 1
          }
        ]
      },
      "rewards": [
        {
          "type": "recruit_resident",
          "resident_id": "npc_miller"
        }
      ]
    }
  ]
}

};
