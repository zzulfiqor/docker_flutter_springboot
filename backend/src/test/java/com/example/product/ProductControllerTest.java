package com.example.product;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import java.math.BigDecimal;
import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class ProductControllerTest {

    @Autowired MockMvc mvc;
    @Autowired ObjectMapper mapper;
    @Autowired ProductRepository repo;

    @BeforeEach
    void setUp() {
        repo.deleteAll();
    }

    @Test
    void getAll_returnsEmptyList() throws Exception {
        mvc.perform(get("/api/products"))
           .andExpect(status().isOk())
           .andExpect(content().json("[]"));
    }

    @Test
    void createProduct_validInput_returns201() throws Exception {
        var body = Map.of("name", "Widget", "price", 9.99, "stock", 10);
        mvc.perform(post("/api/products")
               .contentType(MediaType.APPLICATION_JSON)
               .content(mapper.writeValueAsString(body)))
           .andExpect(status().isCreated())
           .andExpect(jsonPath("$.name").value("Widget"))
           .andExpect(jsonPath("$.id").isNumber());
    }

    @Test
    void createProduct_blankName_returns400() throws Exception {
        var body = Map.of("name", "", "price", 9.99, "stock", 10);
        mvc.perform(post("/api/products")
               .contentType(MediaType.APPLICATION_JSON)
               .content(mapper.writeValueAsString(body)))
           .andExpect(status().isBadRequest());
    }

    @Test
    void getById_existingId_returns200() throws Exception {
        var saved = repo.save(new Product("Gadget", new BigDecimal("19.99"), 5));
        mvc.perform(get("/api/products/" + saved.getId()))
           .andExpect(status().isOk())
           .andExpect(jsonPath("$.name").value("Gadget"));
    }

    @Test
    void getById_notFound_returns404() throws Exception {
        mvc.perform(get("/api/products/999999"))
           .andExpect(status().isNotFound());
    }

    @Test
    void updateProduct_existingId_returns200() throws Exception {
        var saved = repo.save(new Product("Old Name", new BigDecimal("5.00"), 3));
        var body = Map.of("name", "New Name", "price", 7.50, "stock", 8);
        mvc.perform(put("/api/products/" + saved.getId())
               .contentType(MediaType.APPLICATION_JSON)
               .content(mapper.writeValueAsString(body)))
           .andExpect(status().isOk())
           .andExpect(jsonPath("$.name").value("New Name"));
    }

    @Test
    void updateProduct_notFound_returns404() throws Exception {
        var body = Map.of("name", "X", "price", 1.0, "stock", 1);
        mvc.perform(put("/api/products/999999")
               .contentType(MediaType.APPLICATION_JSON)
               .content(mapper.writeValueAsString(body)))
           .andExpect(status().isNotFound());
    }

    @Test
    void deleteProduct_existingId_returns204() throws Exception {
        var saved = repo.save(new Product("ToDelete", new BigDecimal("1.00"), 1));
        mvc.perform(delete("/api/products/" + saved.getId()))
           .andExpect(status().isNoContent());
    }

    @Test
    void deleteProduct_notFound_returns404() throws Exception {
        mvc.perform(delete("/api/products/999999"))
           .andExpect(status().isNotFound());
    }
}
