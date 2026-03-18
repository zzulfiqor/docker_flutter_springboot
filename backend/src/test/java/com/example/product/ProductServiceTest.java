package com.example.product;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ProductServiceTest {

    @Mock ProductRepository repo;
    @InjectMocks ProductService service;

    @Test
    void findAll_returnsList() {
        var p = new Product("Widget", new BigDecimal("9.99"), 10);
        when(repo.findAll()).thenReturn(List.of(p));
        assertThat(service.findAll()).containsExactly(p);
    }

    @Test
    void findById_existingId_returnsProduct() {
        var p = new Product("Widget", new BigDecimal("9.99"), 10);
        when(repo.findById(1L)).thenReturn(Optional.of(p));
        assertThat(service.findById(1L)).isEqualTo(p);
    }

    @Test
    void findById_missingId_throwsException() {
        when(repo.findById(99L)).thenReturn(Optional.empty());
        assertThatThrownBy(() -> service.findById(99L))
            .isInstanceOf(ProductNotFoundException.class);
    }

    @Test
    void save_persistsAndReturnsProduct() {
        var p = new Product("Widget", new BigDecimal("9.99"), 10);
        when(repo.save(p)).thenReturn(p);
        assertThat(service.save(p)).isEqualTo(p);
    }

    @Test
    void update_existingId_updatesAndReturnsProduct() {
        var existing = new Product("Old", new BigDecimal("1.00"), 5);
        var updated = new Product("New", new BigDecimal("2.00"), 10);
        when(repo.findById(1L)).thenReturn(Optional.of(existing));
        when(repo.save(existing)).thenReturn(existing);
        var result = service.update(1L, updated);
        assertThat(result.getName()).isEqualTo("New");
        assertThat(result.getPrice()).isEqualByComparingTo("2.00");
        assertThat(result.getStock()).isEqualTo(10);
    }

    @Test
    void update_missingId_throwsException() {
        when(repo.findById(99L)).thenReturn(Optional.empty());
        assertThatThrownBy(() -> service.update(99L, new Product("X", new BigDecimal("1.00"), 1)))
            .isInstanceOf(ProductNotFoundException.class);
    }

    @Test
    void delete_existingId_deletesProduct() {
        var p = new Product("Widget", new BigDecimal("9.99"), 10);
        when(repo.findById(1L)).thenReturn(Optional.of(p));
        service.delete(1L);
        verify(repo).deleteById(1L);
    }

    @Test
    void delete_missingId_throwsException() {
        when(repo.findById(99L)).thenReturn(Optional.empty());
        assertThatThrownBy(() -> service.delete(99L))
            .isInstanceOf(ProductNotFoundException.class);
    }
}
